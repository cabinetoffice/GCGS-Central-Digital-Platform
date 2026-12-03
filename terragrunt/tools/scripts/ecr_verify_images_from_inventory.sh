#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Verifies that images referenced in an ECS inventory JSONL exist in ECR and are ACTIVE.

Input inventory format: JSONL produced by tools/scripts/ecs_image_inventory.sh

Exit codes:
  0 = all checked images are ACTIVE (or ignored)
  1 = one or more images are not ACTIVE / missing (and not ignored)
  2 = usage / input error

Requirements:
  - aws cli v2, jq
  - IAM perms: ecr:DescribeImages

Usage:
  ecr_verify_images_from_inventory.sh --inventory <file.jsonl> [--profile <profile>] [--only-account <12-digit>] [--ignore <repo:tag|repo@sha256:...>]... [--ignore-missing]
EOF
}

inventory=""
profile=""
only_account=""
ignore_missing="0"

declare -A ignore_refs=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --inventory)
      inventory="${2:-}"; shift 2
      ;;
    --profile)
      profile="${2:-}"; shift 2
      ;;
    --only-account)
      only_account="${2:-}"; shift 2
      ;;
    --ignore)
      ref="${2:-}"; shift 2
      if [[ -z "${ref}" ]]; then
        echo "Missing value for --ignore" >&2
        exit 2
      fi
      ignore_refs["${ref}"]="1"
      ;;
    --ignore-missing)
      ignore_missing="1"; shift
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

echo "Inventory: ${inventory}" >&2
if [[ -n "${profile}" ]]; then echo "Profile: ${profile}" >&2; fi
if [[ -n "${only_account}" ]]; then echo "Only account: ${only_account}" >&2; fi
if [[ "${ignore_missing}" == "1" ]]; then echo "Ignore missing: yes" >&2; fi
if [[ "${#ignore_refs[@]}" -gt 0 ]]; then echo "Ignore refs: ${#ignore_refs[@]}" >&2; fi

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

total="$(jq 'length' "${targets_json}")"
echo "Unique ECR image references in inventory: ${total}" >&2
if [[ "${total}" -eq 0 ]]; then
  exit 0
fi

bad="0"
checked="0"
missing="0"
non_active="0"
errors="0"
ignored="0"

describe_status() {
  local region="$1"
  local repo="$2"
  local kind="$3" # tag|digest
  local value="$4"

  local err_file out status digest
  err_file="${tmpdir}/ecr.describe.err.$RANDOM"

  if [[ "${kind}" == "tag" ]]; then
    if out="$(aws_cli ecr describe-images \
      --region "${region}" \
      --repository-name "${repo}" \
      --filter imageStatus=ANY \
      --image-ids imageTag="${value}" \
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
      --image-ids imageDigest="${value}" \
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

  echo "ERROR $(tr '\n' ' ' <"${err_file}")"
  return 0
}

while IFS= read -r t; do
  account="$(jq -r '.account' <<<"${t}")"
  region="$(jq -r '.region' <<<"${t}")"
  repo="$(jq -r '.repo' <<<"${t}")"
  tag="$(jq -r '.tag // empty' <<<"${t}")"
  digest="$(jq -r '.digest // empty' <<<"${t}")"

  if [[ -n "${only_account}" && "${account}" != "${only_account}" ]]; then
    continue
  fi

  if [[ -n "${digest}" ]]; then
    ref="${repo}@${digest}"
    kind="digest"
    value="${digest}"
  else
    ref="${repo}:${tag}"
    kind="tag"
    value="${tag}"
  fi

  if [[ -n "${ignore_refs[${ref}]:-}" ]]; then
    ignored="$((ignored + 1))"
    continue
  fi

  checked="$((checked + 1))"
  res="$(describe_status "${region}" "${repo}" "${kind}" "${value}")"
  if [[ "${res}" == "MISSING" ]]; then
    missing="$((missing + 1))"
    if [[ "${ignore_missing}" == "1" ]]; then
      continue
    fi
    echo "${region}/${repo} ${ref} MISSING" >&2
    bad="1"
    continue
  fi
  if [[ "${res}" == ERROR* ]]; then
    errors="$((errors + 1))"
    echo "${region}/${repo} ${ref} ${res}" >&2
    bad="1"
    continue
  fi

  status="$(awk '{print $1}' <<<"${res}")"
  got_digest="$(awk '{print $2}' <<<"${res}")"
  if [[ "${status}" != "ACTIVE" ]]; then
    non_active="$((non_active + 1))"
    echo "${region}/${repo} ${ref} ${status} ${got_digest}" >&2
    bad="1"
  fi
done < <(jq -c '.[]' "${targets_json}")

echo "Done. Checked=${checked} Ignored=${ignored} Missing=${missing} NonActive=${non_active} Errors=${errors}" >&2
if [[ "${bad}" == "1" ]]; then
  exit 1
fi
exit 0

