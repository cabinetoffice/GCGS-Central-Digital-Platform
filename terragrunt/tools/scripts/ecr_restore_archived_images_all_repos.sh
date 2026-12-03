#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Restores archived ECR images across ALL repositories in an AWS region (current caller account).

Default is DRY RUN (prints what it would restore). Use --apply to perform restores.

Requirements:
  - aws cli v2, jq
  - IAM perms: sts:GetCallerIdentity, ecr:DescribeRepositories, ecr:DescribeImages, ecr:UpdateImageStorageClass

Usage:
  ecr_restore_archived_images_all_repos.sh --region <aws-region> [--profile <profile>] [--repo-regex <regex>] [--apply] [--max-restore <n>]

Notes:
  - Restoring archived images can take minutes before pulls succeed.
  - Multi-arch manifest lists / indexes may require restoring referenced digests first; this script will chase those dependencies.
  - Run once per region (ECR is region-scoped).
EOF
}

region="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
profile=""
repo_regex=""
apply="0"
max_restore="0"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --region)
      region="${2:-}"; shift 2
      ;;
    --profile)
      profile="${2:-}"; shift 2
      ;;
    --repo-regex)
      repo_regex="${2:-}"; shift 2
      ;;
    --apply)
      apply="1"; shift
      ;;
    --max-restore)
      max_restore="${2:-0}"; shift 2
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

if [[ -z "${region}" ]]; then
  echo "Missing --region (or set AWS_REGION/AWS_DEFAULT_REGION)." >&2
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
echo "Caller account: ${caller_account}" >&2
echo "Region: ${region}" >&2
if [[ -n "${profile}" ]]; then echo "Profile: ${profile}" >&2; fi
if [[ -n "${repo_regex}" ]]; then echo "Repo filter regex: ${repo_regex}" >&2; fi
if [[ "${apply}" == "1" ]]; then echo "Mode: APPLY" >&2; else echo "Mode: DRY RUN" >&2; fi

restore_count="0"
restore_failure_count="0"

# Tracks restore attempts to avoid loops when chasing manifest-list dependencies.
# Keyed by: region|repo|digest
declare -A restore_seen=()

describe_digest_status() {
  local repo="$1"
  local digest="$2"

  local err_file out status out_digest
  err_file="${tmpdir}/ecr.describe.err.$RANDOM"
  if out="$(aws_cli ecr describe-images \
      --region "${region}" \
      --repository-name "${repo}" \
      --filter imageStatus=ANY \
      --image-ids imageDigest="${digest}" \
      --query 'imageDetails[0].[imageStatus,imageDigest]' \
      --output text 2>"${err_file}")"; then
    status="$(awk '{print $1}' <<<"${out}")"
    out_digest="$(awk '{print $2}' <<<"${out}")"
    echo "${status} ${out_digest}"
    return 0
  fi

  if grep -q 'ImageNotFoundException' "${err_file}"; then
    echo "MISSING"
    return 0
  fi
  echo "ERROR $(tr '\n' ' ' <"${err_file}")"
  return 0
}

wait_for_active() {
  local repo="$1"
  local digest="$2"
  local timeout_secs="${3:-900}"

  local start now sleep_secs res status
  start="$(date +%s)"
  sleep_secs="5"

  while true; do
    res="$(describe_digest_status "${repo}" "${digest}")"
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

describe_digest_archived_digest() {
  local repo="$1"
  local digest="$2"

  local err_file out status out_digest
  err_file="${tmpdir}/ecr.describe.err.$RANDOM"
  if out="$(aws_cli ecr describe-images \
      --region "${region}" \
      --repository-name "${repo}" \
      --filter imageStatus=ANY \
      --image-ids imageDigest="${digest}" \
      --query 'imageDetails[0].[imageStatus,imageDigest]' \
      --output text 2>"${err_file}")"; then
    status="$(awk '{print $1}' <<<"${out}")"
    out_digest="$(awk '{print $2}' <<<"${out}")"
    if [[ "${status}" == "ARCHIVED" && -n "${out_digest}" && "${out_digest}" != "None" ]]; then
      echo "${out_digest}"
    fi
    return 0
  fi

  if grep -q 'ImageNotFoundException' "${err_file}"; then
    return 0
  fi
  echo "WARN: describe-images failed for ${region}/${repo}@${digest}: $(tr '\n' ' ' <"${err_file}")" >&2
  return 0
}

restore_digest() {
  local repo="$1"
  local digest="$2"

  local key="${region}|${repo}|${digest}"
  if [[ -n "${restore_seen[${key}]:-}" ]]; then
    return 0
  fi
  restore_seen["${key}"]="1"

  if [[ "${apply}" != "1" ]]; then
    echo "DRY RUN: aws ecr update-image-storage-class --region ${region} --repository-name ${repo} --image-id imageDigest=${digest} --target-storage-class STANDARD"
    return 0
  fi

  local err_file dep dep_res dep_status dep_digest
  err_file="${tmpdir}/ecr.restore.err.$RANDOM"

  if aws_cli ecr update-image-storage-class \
      --region "${region}" \
      --repository-name "${repo}" \
      --image-id imageDigest="${digest}" \
      --target-storage-class STANDARD \
      --output json >/dev/null 2>"${err_file}"; then
    return 0
  fi

  dep="$(grep -Eo 'sha256:[0-9a-f]{64}' "${err_file}" | head -n 1 || true)"
  if [[ -n "${dep}" && "${dep}" != "${digest}" ]]; then
    dep_res="$(describe_digest_status "${repo}" "${dep}")"
    if [[ "${dep_res}" != "MISSING" && "${dep_res}" != ERROR* ]]; then
      dep_status="$(awk '{print $1}' <<<"${dep_res}")"
      dep_digest="$(awk '{print $2}' <<<"${dep_res}")"

      if [[ "${dep_status}" == "ARCHIVED" && -n "${dep_digest}" && "${dep_digest}" != "None" ]]; then
        restore_digest "${repo}" "${dep_digest}"
      fi
      if [[ "${dep_status}" == "ACTIVATING" ]]; then
        wait_for_active "${repo}" "${dep}" "900" || true
      fi

      if aws_cli ecr update-image-storage-class \
          --region "${region}" \
          --repository-name "${repo}" \
          --image-id imageDigest="${digest}" \
          --target-storage-class STANDARD \
          --output json >/dev/null 2>"${err_file}"; then
        return 0
      fi
    fi
  fi

  echo "WARN: restore failed for ${region}/${repo}@${digest}: $(tr '\n' ' ' <"${err_file}")" >&2
  restore_failure_count="$((restore_failure_count + 1))"
  return 0
}

repos_json="${tmpdir}/repos.json"
aws_cli ecr describe-repositories --region "${region}" --output json > "${repos_json}"

if [[ -n "${repo_regex}" ]]; then
  mapfile -t repos < <(jq -r --arg re "${repo_regex}" '.repositories[]?.repositoryName | select(test($re))' "${repos_json}")
else
  mapfile -t repos < <(jq -r '.repositories[]?.repositoryName' "${repos_json}")
fi

echo "Repositories: ${#repos[@]}" >&2
if [[ "${#repos[@]}" -eq 0 ]]; then
  exit 0
fi

for repo in "${repos[@]}"; do
  echo "Scanning repo: ${repo}" >&2

  repo_safe="$(tr '/:' '__' <<<"${repo}")"
  images_json="${tmpdir}/images.${repo_safe}.json"
  if ! aws_cli ecr describe-images --region "${region}" --repository-name "${repo}" --filter imageStatus=ARCHIVED --output json > "${images_json}" 2>"${tmpdir}/describe-images.${repo_safe}.err"; then
    echo "WARN: describe-images failed for ${region}/${repo}: $(tr '\n' ' ' <\"${tmpdir}/describe-images.${repo_safe}.err\")" >&2
    continue
  fi

  mapfile -t digests < <(jq -r '.imageDetails[]? | .imageDigest' "${images_json}" | sort -u)
  if [[ "${#digests[@]}" -eq 0 ]]; then
    continue
  fi

  for digest in "${digests[@]}"; do
    if [[ "${max_restore}" -gt 0 && "${restore_count}" -ge "${max_restore}" ]]; then
      echo "Reached --max-restore=${max_restore}; stopping." >&2
      echo "Done. RestoresTriggered=${restore_count} Failures=${restore_failure_count}" >&2
      exit 0
    fi
    restore_digest "${repo}" "${digest}"
    restore_count="$((restore_count + 1))"
  done
done

echo "Done. RestoresTriggered=${restore_count} Failures=${restore_failure_count}" >&2
