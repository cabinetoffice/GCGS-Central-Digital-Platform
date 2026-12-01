#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/../grafana/terraform" && pwd)"

# shellcheck source=grafana-env.sh
source "${SCRIPT_DIR}/grafana-env.sh"

ACCOUNT_ID="${TF_VAR_cloudwatch_account_id}"
ENVIRONMENT="${TG_ENVIRONMENT:-development}"

auth_header() {
  if [[ "${TF_VAR_grafana_token}" == Bearer\ * ]]; then
    printf '%s' "Authorization: ${TF_VAR_grafana_token}"
  else
    printf '%s' "Authorization: Bearer ${TF_VAR_grafana_token}"
  fi
}

echo "Grafana apply:"
echo "  environment=${ENVIRONMENT}"
echo "  aws_account_id=${ACCOUNT_ID}"
echo "  grafana_url=${TF_VAR_grafana_url}"

if command -v curl >/dev/null 2>&1; then
  set +e
  CURL_OUT="$(curl -sS -o /tmp/grafana-auth-check.json -w "%{http_code}" \
    -H "$(auth_header)" \
    "${TF_VAR_grafana_url%/}/api/user")"
  CURL_STATUS=$?
  set -e

  if [ "${CURL_STATUS}" -ne 0 ] || [ "${CURL_OUT}" -ge 400 ]; then
    echo "ERROR: Grafana API auth check failed (http=${CURL_OUT}, curl_exit=${CURL_STATUS})." >&2
    if [ -f /tmp/grafana-auth-check.json ]; then
      echo "Response:" >&2
      sed -n '1,50p' /tmp/grafana-auth-check.json >&2 || true
    fi
    cat >&2 <<'EOF'

Likely causes:
  - The Grafana API token is missing/invalid (common after deleting/recreating the Grafana DB).
EOF
    exit 1
  fi

  set +e
  HEALTH_OUT="$(curl -sS -o /tmp/grafana-health-check.json -w "%{http_code}" \
    -H "$(auth_header)" \
    "${TF_VAR_grafana_url%/}/api/health")"
  HEALTH_STATUS=$?
  set -e

  if [ "${HEALTH_STATUS}" -ne 0 ] || [ "${HEALTH_OUT}" -ge 400 ]; then
    echo "ERROR: Grafana health check failed (http=${HEALTH_OUT}, curl_exit=${HEALTH_STATUS})." >&2
    if [ -f /tmp/grafana-health-check.json ]; then
      echo "Response:" >&2
      sed -n '1,80p' /tmp/grafana-health-check.json >&2 || true
    fi
    exit 1
  fi

  if [ -f /tmp/grafana-health-check.json ] && ! grep -Eq '"database"[[:space:]]*:[[:space:]]*"ok"' /tmp/grafana-health-check.json; then
    echo "ERROR: Grafana is responding but its database health is not OK." >&2
    echo "Response:" >&2
    sed -n '1,80p' /tmp/grafana-health-check.json >&2 || true
    cat >&2 <<'EOF'

Likely causes:
  - Grafana cannot connect to its Postgres database (common after DB password rotation or failed DB restore).
  - The DB credentials secret and the actual DB user password are out of sync.

Fix:
  - Restore DB connectivity / credentials and restart the Grafana service (ECS) so it re-reads the secret.
EOF
    exit 1
  fi
fi

cd "${ROOT_DIR}"

terraform init -input=false -reconfigure \
  -backend-config="bucket=tfstate-cdp-sirsi-${ENVIRONMENT}-${ACCOUNT_ID}" \
  -backend-config="key=tools/grafana/terraform/terraform.tfstate" \
  -backend-config="region=eu-west-2" \
  -backend-config="encrypt=true" \
  -backend-config="use_lockfile=true"

PLAN_FILE="/tmp/grafana-${ENVIRONMENT}-${ACCOUNT_ID}-$$.tfplan"
cleanup() {
  rm -f "${PLAN_FILE}" >/dev/null 2>&1 || true
}
trap cleanup EXIT

terraform plan -input=false -out="${PLAN_FILE}" -var-file="env/${ENVIRONMENT}.tfvars"
terraform apply -input=false "${PLAN_FILE}"
