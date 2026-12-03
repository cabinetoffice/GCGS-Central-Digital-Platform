#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Restores archived ECR images listed in an inventory JSONL (typically produced by ecs_image_inventory.sh).

Default behavior:
  - Restores only images that belong to the CURRENT caller account (so you can run this
    while assumed into the orchestrator account and it will only touch orchestrator ECR).
  - Skips missing images/tags silently.

Requirements:
  - aws cli v2, jq
  - IAM perms: sts:GetCallerIdentity, ecr:DescribeImages, ecr:UpdateImageStorageClass

Usage:
  ecr_restore_archived_images_from_inventory.sh --inventory <file.jsonl> [--profile <profile>] [--apply] [--max-restore <n>] [--only-account <12-digit>] [--wait-timeout-secs <n>]
EOF
}

inventory=""
profile=""
apply="0"
max_restore="0"
only_account=""
wait_timeout_secs="1200"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --inventory)
      inventory="${2:-}"; shift 2
      ;;
    --profile)
      profile="${2:-}"; shift 2
      ;;
    --apply)
      apply="1"; shift
      ;;
    --max-restore)
      max_restore="${2:-0}"; shift 2
      ;;
    --only-account)
      only_account="${2:-}"; shift 2
      ;;
    --wait-timeout-secs)
      wait_timeout_secs="${2:-1200}"; shift 2
      ;;
    -h|--help)
      usage; exit 0
      ;;
    *)
      echo "Unknown arg: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "${inventory}" ]]; then
  echo "Missing --inventory <file.jsonl>." >&2
  exit 2
fi
if [[ ! -f "${inventory}" ]]; then
  echo "Inventory not found: ${inventory}" >&2
  exit 2
fi

aws_cli() {
  if [[ -n "${profile}" ]]; then
    aws --profile "${profile}" "$@"
  else
    aws "$@"
  fi
}

tmpdir="$(mktemp -d)"
trap 'rm -rf "${tmpdir}"' EXIT

caller_account="$(aws_cli sts get-caller-identity --query Account --output text)"
if [[ -z "${only_account}" ]]; then
  only_account="${caller_account}"
fi

echo "Caller account: ${caller_account}" >&2
if [[ -n "${profile}" ]]; then echo "Profile: ${profile}" >&2; fi
echo "Inventory: ${inventory}" >&2
echo "Restoring only account: ${only_account}" >&2
echo "Wait timeout (seconds): ${wait_timeout_secs}" >&2
if [[ "${apply}" == "1" ]]; then echo "Mode: APPLY" >&2; else echo "Mode: DRY RUN" >&2; fi

restore_count="0"
restore_failure_count="0"
skipped_other_account="0"
missing_count="0"
checked_count="0"

# Tracks restore attempts to avoid loops when chasing manifest-list dependencies.
# Keyed by: region|repo|digest
declare -A restore_seen=()

# Keys for digests we attempted to restore (repo|digest). Used for reconciliation.
declare -A attempted_restore=()

describe_one() {
  local region="$1"
  local repo="$2"
  local id_kind="$3" # tag|digest
  local id_value="$4"

  local err_file out status digest
  err_file="${tmpdir}/ecr.describe.err.$RANDOM"

  if [[ "${id_kind}" == "tag" ]]; then
    if out="$(aws_cli ecr describe-images \
      --region "${region}" \
      --repository-name "${repo}" \
      --filter imageStatus=ANY \
      --image-ids imageTag="${id_value}" \
      --query 'imageDetails[0].[imageStatus,imageDigest]' \
      --output text 2>"${err_file}")"; then
      status="$(awk '{print $1}' <<<"${out}")"
      digest="$(awk '{print $2}' <<<"${out}")"
      echo "${status} ${digest}"
      return 0
    fi
  else
    if out="$(aws_cli ecr describe-images \
      --region "${region}" \
      --repository-name "${repo}" \
      --filter imageStatus=ANY \
      --image-ids imageDigest="${id_value}" \
      --query 'imageDetails[0].[imageStatus,imageDigest]' \
      --output text 2>"${err_file}")"; then
      status="$(awk '{print $1}' <<<"${out}")"
      digest="$(awk '{print $2}' <<<"${out}")"
      echo "${status} ${digest}"
      return 0
    fi
  fi

  if grep -q 'ImageNotFoundException' "${err_file}"; then
    echo "MISSING"
    return 0
  fi

  # Other errors: surface them but keep going.
  echo "ERROR $(tr '\n' ' ' <"${err_file}")"
  return 0
}

wait_for_active() {
  local region="$1"
  local repo="$2"
  local digest="$3"
  local timeout_secs="${4:-1200}"

  local start now sleep_secs res status
  start="$(date +%s)"
  sleep_secs="5"

  echo "INFO: waiting for ${region}/${repo}@${digest} to become ACTIVE (timeout ${timeout_secs}s)..." >&2
  while true; do
    res="$(describe_one "${region}" "${repo}" "digest" "${digest}")"
    if [[ "${res}" == "MISSING" || "${res}" == ERROR* ]]; then
      return 1
    fi
    status="$(awk '{print $1}' <<<"${res}")"
    if [[ "${status}" == "ACTIVE" ]]; then
      return 0
    fi
    if [[ "${status}" != "ACTIVATING" ]]; then
      return 1
    fi

    now="$(date +%s)"
    if (( now - start >= timeout_secs )); then
      return 1
    fi

    sleep "${sleep_secs}"
    if [[ "${sleep_secs}" -lt 60 ]]; then
      sleep_secs="$((sleep_secs * 2))"
      if [[ "${sleep_secs}" -gt 60 ]]; then sleep_secs="60"; fi
    fi
  done
}

restore_digest_once() {
  local region="$1"
  local repo="$2"
  local digest="$3"
  local err_file="$4"

  aws_cli ecr update-image-storage-class \
    --region "${region}" \
    --repository-name "${repo}" \
    --image-id imageDigest="${digest}" \
    --target-storage-class STANDARD \
    --output json >/dev/null 2>"${err_file}"
}

restore_digest() {
  local region="$1"
  local repo="$2"
  local digest="$3"

  attempted_restore["${repo}|${digest}"]="1"

  local key="${region}|${repo}|${digest}"
  if [[ -n "${restore_seen[${key}]:-}" ]]; then
    return 0
  fi
  restore_seen["${key}"]="1"

  if [[ "${apply}" != "1" ]]; then
    echo "DRY RUN: aws ecr update-image-storage-class --region ${region} --repository-name ${repo} --image-id imageDigest=${digest} --target-storage-class STANDARD"
    return 0
  fi

  local err_file dep res status dep_digest
  err_file="${tmpdir}/ecr.restore.err.$RANDOM"

  if restore_digest_once "${region}" "${repo}" "${digest}" "${err_file}"; then
    echo "INFO: restore started for ${region}/${repo}@${digest}" >&2
    return 2
  fi

  # NOTE: waiting is handled in the caller reconciliation loop so we don't block on the first item.
  if grep -q 'is in ACTIVATING state' "${err_file}"; then
    return 2
  fi

  # ECR can reject restoring a manifest list/index if any referenced digest is still ARCHIVED/ACTIVATING.
  # Example errors:
  # - points to an image in ARCHIVED state: sha256:...
  # - points to an image in ACTIVATING state: sha256:...
  mapfile -t deps < <(grep -Eo 'sha256:[0-9a-f]{64}' "${err_file}" | sort -u)
  for dep in "${deps[@]:-}"; do
    if [[ -z "${dep}" || "${dep}" == "${digest}" ]]; then
      continue
    fi
    res="$(describe_one "${region}" "${repo}" "digest" "${dep}")"
    if [[ "${res}" == "MISSING" || "${res}" == ERROR* ]]; then
      continue
    fi
    status="$(awk '{print $1}' <<<"${res}")"
    dep_digest="$(awk '{print $2}' <<<"${res}")"

    if [[ "${status}" == "ARCHIVED" && -n "${dep_digest}" && "${dep_digest}" != "None" ]]; then
      attempted_restore["${repo}|${dep_digest}"]="1"
      restore_digest "${region}" "${repo}" "${dep_digest}" || true
    fi
  done

  # Dependencies were kicked; caller should retry after they become ACTIVE.
  if [[ "${#deps[@]}" -gt 0 ]]; then
    return 2
  fi

  echo "WARN: restore failed for ${region}/${repo}@${digest}: $(tr '\n' ' ' <"${err_file}")" >&2
  restore_failure_count="$((restore_failure_count + 1))"
  return 1
}

# Reduce to unique ECR identifiers per (account, region, repo, tag, digest).
targets_json="${tmpdir}/targets.json"
jq -s '
  [
    .[]
    | select(.ecr == true)
    | {
        account: .account,
        region: .imageRegion,
        repo: .repo,
        tag: (.tag // null),
        digest: (.digest // null)
      }
  ]
  | unique_by([.account,.region,.repo,.tag,.digest])
' "${inventory}" > "${targets_json}"

target_count="$(jq 'length' "${targets_json}")"
echo "Unique ECR image references in inventory: ${target_count}" >&2
if [[ "${target_count}" -eq 0 ]]; then
  exit 0
fi

while IFS= read -r t; do
  account="$(jq -r '.account' <<<"${t}")"
  region="$(jq -r '.region' <<<"${t}")"
  repo="$(jq -r '.repo' <<<"${t}")"
  tag="$(jq -r '.tag // empty' <<<"${t}")"
  digest="$(jq -r '.digest // empty' <<<"${t}")"

  if [[ "${account}" != "${only_account}" ]]; then
    skipped_other_account="$((skipped_other_account + 1))"
    continue
  fi

  checked_count="$((checked_count + 1))"

  if [[ -n "${digest}" ]]; then
    res="$(describe_one "${region}" "${repo}" "digest" "${digest}")"
  else
    res="$(describe_one "${region}" "${repo}" "tag" "${tag}")"
  fi

  if [[ "${res}" == "MISSING" ]]; then
    missing_count="$((missing_count + 1))"
    continue
  fi
  if [[ "${res}" == ERROR* ]]; then
    echo "WARN: ${account}/${region}/${repo} ${tag}${digest:+@${digest}}: ${res#ERROR }" >&2
    continue
  fi

  status="$(awk '{print $1}' <<<"${res}")"
  got_digest="$(awk '{print $2}' <<<"${res}")"

  if [[ "${status}" == "ARCHIVED" && -n "${got_digest}" && "${got_digest}" != "None" ]]; then
    if [[ "${max_restore}" -gt 0 && "${restore_count}" -ge "${max_restore}" ]]; then
      echo "Reached --max-restore=${max_restore}; stopping." >&2
      break
    fi
    attempted_restore["${repo}|${got_digest}"]="1"
    restore_digest "${region}" "${repo}" "${got_digest}" || true
    restore_count="$((restore_count + 1))"
  fi
done < <(jq -c '.[]' "${targets_json}")

if [[ "${apply}" == "1" ]]; then
  # Reconciliation loop: don't block on the first image; kick all restores first, then wait/retry across all repos.
  # Keys are region|repo|digest but region is constant here.
  declare -A pending_wait=()
  declare -A pending_retry=()

  # Seed pending sets from the digests we attempted (wait for ACTIVATING, retry for ARCHIVED).
  for key in "${!attempted_restore[@]}"; do
    repo="${key%%|*}"
    digest="${key#*|}"
    res="$(describe_one "${region}" "${repo}" "digest" "${digest}")"
    if [[ "${res}" == "MISSING" || "${res}" == ERROR* ]]; then
      continue
    fi
    st="$(awk '{print $1}' <<<"${res}")"
    if [[ "${st}" == "ACTIVATING" ]]; then
      pending_wait["${key}"]="1"
      pending_retry["${key}"]="1"
    elif [[ "${st}" == "ARCHIVED" ]]; then
      pending_retry["${key}"]="1"
    fi
  done

  echo "INFO: reconcile start: retry=${#pending_retry[@]} wait=${#pending_wait[@]} timeout=${wait_timeout_secs}s" >&2

  start="$(date +%s)"
  last_log="${start}"
  sleep_secs="5"
  while true; do
    now="$(date +%s)"
    if (( now - start >= wait_timeout_secs )); then
      break
    fi

    if (( now - last_log >= 15 )); then
      echo "INFO: reconcile: retry=${#pending_retry[@]} wait=${#pending_wait[@]} elapsed=$((now-start))s" >&2
      last_log="${now}"
    fi

    # Refresh waiters.
    for key in "${!pending_wait[@]}"; do
      repo="${key%%|*}"
      digest="${key#*|}"
      res="$(describe_one "${region}" "${repo}" "digest" "${digest}")"
      if [[ "${res}" == "MISSING" || "${res}" == ERROR* ]]; then
        unset "pending_wait[$key]"
        continue
      fi
      st="$(awk '{print $1}' <<<"${res}")"
      if [[ "${st}" == "ACTIVE" ]]; then
        unset "pending_wait[$key]"
        unset "pending_retry[$key]" 2>/dev/null || true
      elif [[ "${st}" == "ARCHIVED" ]]; then
        # If it somehow fell back to ARCHIVED, stop waiting and retry it.
        unset "pending_wait[$key]"
      fi
    done

    progress="0"
    for key in "${!pending_retry[@]}"; do
      repo="${key%%|*}"
      digest="${key#*|}"

      if [[ -n "${pending_wait[${key}]:-}" ]]; then
        continue
      fi

      # If it's already ACTIVE, we're done.
      res="$(describe_one "${region}" "${repo}" "digest" "${digest}")"
      if [[ "${res}" != "MISSING" && "${res}" != ERROR* ]]; then
        st="$(awk '{print $1}' <<<"${res}")"
        if [[ "${st}" == "ACTIVE" ]]; then
          unset "pending_retry[$key]"
          progress="1"
          continue
        fi
        if [[ "${st}" == "ACTIVATING" ]]; then
          pending_wait["${key}"]="1"
          progress="1"
          continue
        fi
      fi

      # Try again; if it returns 0, we're done; if 2, it needs retry later.
      restore_digest "${region}" "${repo}" "${digest}"
      rc="$?"
      if [[ "${rc}" -eq 0 ]]; then
        unset "pending_retry[$key]"
        progress="1"
      elif [[ "${rc}" -eq 2 ]]; then
        # Only wait if the digest itself is ACTIVATING; otherwise keep it as retry.
        res2="$(describe_one "${region}" "${repo}" "digest" "${digest}")"
        if [[ "${res2}" != "MISSING" && "${res2}" != ERROR* ]]; then
          st2="$(awk '{print $1}' <<<"${res2}")"
          if [[ "${st2}" == "ACTIVATING" ]]; then
            pending_wait["${key}"]="1"
          fi
        fi
        progress="1"
      else
        # Permanent-ish failure; stop retrying it.
        unset "pending_retry[$key]"
      fi
    done

    if [[ "${#pending_retry[@]}" -eq 0 && "${#pending_wait[@]}" -eq 0 ]]; then
      break
    fi

    if [[ "${progress}" == "0" ]]; then
      sleep "${sleep_secs}"
      if [[ "${sleep_secs}" -lt 30 ]]; then
        sleep_secs="$((sleep_secs * 2))"
        if [[ "${sleep_secs}" -gt 30 ]]; then sleep_secs="30"; fi
      fi
    fi
  done

  if [[ "${#pending_retry[@]}" -gt 0 || "${#pending_wait[@]}" -gt 0 ]]; then
    echo "WARN: timed out waiting for all restores to complete (timeout ${wait_timeout_secs}s). Remaining: retry=${#pending_retry[@]} wait=${#pending_wait[@]}" >&2
  fi
fi

echo "Done. Checked=${checked_count} RestoresTriggered=${restore_count} Failures=${restore_failure_count} Missing=${missing_count} SkippedOtherAccount=${skipped_other_account}" >&2
