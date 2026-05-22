#!/usr/bin/env bash
# Queue a consumer pipeline build, poll its timeline until all stages reach a
# terminal state, exit 0 if every stage succeeded.
set -euo pipefail

CONSUMER_BRANCH="${1:?usage: run_e2e_harness.sh <consumer_branch>}"

: "${CONSUMER_PIPELINE_ID:?CONSUMER_PIPELINE_ID required}"
: "${CONSUMER_PROJECT:?CONSUMER_PROJECT required}"
: "${CONSUMER_ORG:?CONSUMER_ORG required}"
: "${FRAMEWORK_REF:?FRAMEWORK_REF required}"
: "${BUNDLE_ID:?BUNDLE_ID required}"
: "${ADO_SP_CLIENT_ID:?ADO_SP_CLIENT_ID required}"
: "${ADO_SP_CLIENT_SECRET:?ADO_SP_CLIENT_SECRET required}"
: "${AZURE_TENANT_ID:?AZURE_TENANT_ID required}"

POLL_INTERVAL_SECONDS="${POLL_INTERVAL_SECONDS:-15}"
POLL_TIMEOUT_SECONDS="${POLL_TIMEOUT_SECONDS:-1800}"

# Exchange SP client_credentials for an ADO bearer token. System.AccessToken
# is scoped under enforceReferencedRepoScopedToken in a way that breaks the
# /runs POST against another pipeline, so we use the same SP-token pattern as
# scripts/onboard_project.sh in ado_management.
echo "[harness] obtaining ADO bearer token via SP client_credentials"
token_response="$(curl -sS -X POST \
  -H "Content-Type: application/x-www-form-urlencoded" \
  --data-urlencode "grant_type=client_credentials" \
  --data-urlencode "client_id=${ADO_SP_CLIENT_ID}" \
  --data-urlencode "client_secret=${ADO_SP_CLIENT_SECRET}" \
  --data-urlencode "scope=499b84ac-1321-427f-aa17-267ca6975798/.default" \
  "https://login.microsoftonline.com/${AZURE_TENANT_ID}/oauth2/v2.0/token")"

ADO_BEARER_TOKEN="$(echo "${token_response}" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("access_token",""))' 2>/dev/null || echo "")"
if [[ -z "${ADO_BEARER_TOKEN}" ]]; then
  echo "[harness] failed to obtain ADO bearer token from SP credentials" >&2
  echo "${token_response}" >&2
  exit 1
fi

echo "[harness] queueing consumer build: branch=${CONSUMER_BRANCH} frameworkRef=${FRAMEWORK_REF} bundle_id=${BUNDLE_ID}"

# Use Pipelines REST POST instead of `az pipelines run` so the call does not
# require the caller's build identity to have Read on the consumer repo.
# `az pipelines run --branch` does a client-side `az repos show` lookup that
# fails when the framework's build identity is not authorized on the consumer
# repo via `resources.repositories`; the REST endpoint trusts the body.
if [[ "${CONSUMER_BRANCH}" == refs/* ]]; then
  CONSUMER_REF="${CONSUMER_BRANCH}"
else
  CONSUMER_REF="refs/heads/${CONSUMER_BRANCH}"
fi

queue_body=$(cat <<EOF
{
  "resources": {"repositories": {"self": {"refName": "${CONSUMER_REF}"}}},
  "templateParameters": {"frameworkRef": "${FRAMEWORK_REF}", "bundleId": "${BUNDLE_ID}"}
}
EOF
)

queue_response_file="$(mktemp)"
queue_status="$(curl -sS \
  -o "${queue_response_file}" \
  -w "%{http_code}" \
  -X POST \
  -H "Authorization: Bearer ${ADO_BEARER_TOKEN}" \
  -H "Content-Type: application/json" \
  -d "${queue_body}" \
  "${CONSUMER_ORG}/${CONSUMER_PROJECT// /%20}/_apis/pipelines/${CONSUMER_PIPELINE_ID}/runs?api-version=7.1")"

if [[ "${queue_status}" != 2* ]]; then
  echo "[harness] queue failed: HTTP ${queue_status}" >&2
  cat "${queue_response_file}" >&2 || true
  echo >&2
  exit 1
fi

queue_json="$(cat "${queue_response_file}")"

BUILD_ID="$(echo "${queue_json}" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
echo "[harness] queued build ${BUILD_ID}"

DEADLINE=$(( $(date +%s) + POLL_TIMEOUT_SECONDS ))

while (( $(date +%s) < DEADLINE )); do
  timeline="$(curl -fsS \
    -H "Authorization: Bearer ${ADO_BEARER_TOKEN}" \
    "${CONSUMER_ORG}/${CONSUMER_PROJECT// /%20}/_apis/build/builds/${BUILD_ID}/timeline?api-version=7.1-preview.2")"

  terminal="$(echo "${timeline}" | python3 -c '
import json, sys
data = json.load(sys.stdin)
stages = [r for r in data.get("records", []) if r.get("type") == "Stage"]
if not stages:
    sys.exit(0)
if all(s.get("state") == "completed" for s in stages):
    results = [s.get("result", "") for s in stages]
    if all(r == "succeeded" for r in results):
        print("succeeded")
    else:
        # Surface the first non-succeeded result so logs are informative
        for r in results:
            if r != "succeeded":
                print(r)
                break
')"

  if [[ -n "${terminal}" ]]; then
    echo "[harness] build ${BUILD_ID} terminal: ${terminal}"
    case "${terminal}" in
      succeeded) exit 0 ;;
      *) exit 1 ;;
    esac
  fi

  sleep "${POLL_INTERVAL_SECONDS}"
done

echo "[harness] timeout waiting for build ${BUILD_ID}" >&2
exit 1
