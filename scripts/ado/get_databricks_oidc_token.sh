#!/usr/bin/env bash
set -euo pipefail

for required_var in SYSTEM_ACCESSTOKEN SYSTEM_OIDCREQUESTURI; do
  if [[ -z "${!required_var:-}" ]]; then
    echo "ERROR: ${required_var} is not set." >&2
    exit 1
  fi
done

if ! command -v curl >/dev/null 2>&1; then
  echo "ERROR: curl is not installed." >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is not installed." >&2
  exit 1
fi

oidc_url="${SYSTEM_OIDCREQUESTURI}"
if [[ "${oidc_url}" == *"?"* ]]; then
  oidc_url="${oidc_url}&api-version=7.1"
else
  oidc_url="${oidc_url}?api-version=7.1"
fi

response="$(curl -sS -X POST "${oidc_url}" \
  -H "Authorization: Bearer ${SYSTEM_ACCESSTOKEN}" \
  -H "Content-Type: application/json" \
  -H "Content-Length: 0")"

token="$(printf '%s' "${response}" | jq -r '.oidcToken // empty')"

if [[ -z "${token}" ]]; then
  echo "ERROR: Failed to retrieve Databricks OIDC token from Azure DevOps." >&2
  exit 1
fi

printf '%s' "${token}"
