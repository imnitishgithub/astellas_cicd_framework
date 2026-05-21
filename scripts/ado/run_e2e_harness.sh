#!/usr/bin/env bash
# Queue a consumer pipeline build, poll its timeline, auto-approve any pending
# Checkpoint.Approval scoped to this build, exit 0 if the build succeeded.
set -euo pipefail

CONSUMER_BRANCH="${1:?usage: run_e2e_harness.sh <consumer_branch>}"

: "${CONSUMER_PIPELINE_ID:?CONSUMER_PIPELINE_ID required}"
: "${CONSUMER_PROJECT:?CONSUMER_PROJECT required}"
: "${CONSUMER_ORG:?CONSUMER_ORG required}"
: "${FRAMEWORK_REF:?FRAMEWORK_REF required}"
: "${BUNDLE_ID:?BUNDLE_ID required}"
: "${SYSTEM_ACCESSTOKEN:?SYSTEM_ACCESSTOKEN required}"

POLL_INTERVAL_SECONDS="${POLL_INTERVAL_SECONDS:-15}"
POLL_TIMEOUT_SECONDS="${POLL_TIMEOUT_SECONDS:-1800}"

echo "[harness] queueing consumer build: branch=${CONSUMER_BRANCH} frameworkRef=${FRAMEWORK_REF} bundle_id=${BUNDLE_ID}"

queue_json="$(az pipelines run \
  --id "${CONSUMER_PIPELINE_ID}" \
  --org "${CONSUMER_ORG}" \
  --project "${CONSUMER_PROJECT}" \
  --branch "${CONSUMER_BRANCH}" \
  --parameters "frameworkRef=${FRAMEWORK_REF}" "bundleId=${BUNDLE_ID}" \
  -o json)"

BUILD_ID="$(echo "${queue_json}" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
echo "[harness] queued build ${BUILD_ID}"

DEADLINE=$(( $(date +%s) + POLL_TIMEOUT_SECONDS ))

while (( $(date +%s) < DEADLINE )); do
  timeline="$(curl -fsS \
    -H "Authorization: Bearer ${SYSTEM_ACCESSTOKEN}" \
    "${CONSUMER_ORG}/${CONSUMER_PROJECT// /%20}/_apis/build/builds/${BUILD_ID}/timeline?api-version=7.1-preview.2")"

  pending="$(echo "${timeline}" | python3 -c '
import json, sys
data = json.load(sys.stdin)
for r in data.get("records", []):
    if r.get("type") == "Checkpoint.Approval" and r.get("state") == "pending":
        print(r["id"])
')"

  if [[ -n "${pending}" ]]; then
    while IFS= read -r approval_id; do
      echo "[harness] approving ${approval_id}"
      curl -fsS -X PATCH \
        -H "Authorization: Bearer ${SYSTEM_ACCESSTOKEN}" \
        -H "Content-Type: application/json" \
        -d "[{\"approvalId\":\"${approval_id}\",\"status\":\"approved\",\"comment\":\"harness auto-approve\"}]" \
        "${CONSUMER_ORG}/${CONSUMER_PROJECT// /%20}/_apis/pipelines/approvals?api-version=7.1-preview.1" \
        >/dev/null
    done <<< "${pending}"
  fi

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
