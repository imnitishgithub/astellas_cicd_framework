#!/usr/bin/env bash
set -euo pipefail

JSON_FILE="$1"
TARGET="$2"

if [[ -z "${JSON_FILE:-}" || -z "${TARGET:-}" ]]; then
  echo "Usage: validate_wheel_versions.sh <bundle_validate_json> <target>"
  exit 1
fi

echo "Validating wheel versions for target: $TARGET"
echo "Reading bundle validate JSON: $JSON_FILE"

echo "Extracting wheel paths from JSON..."

WHEEL_PATHS=$(python3 <<EOF
import json, sys

def find_wheels(obj, results):
    if isinstance(obj, dict):
        for v in obj.values():
            find_wheels(v, results)
    elif isinstance(obj, list):
        for v in obj:
            find_wheels(v, results)
    elif isinstance(obj, str):
        if obj.startswith("/Volumes/") and obj.endswith(".whl"):
            results.add(obj)

results = set()
with open("$JSON_FILE") as f:
    data = json.load(f)
find_wheels(data, results)

for r in sorted(results):
    print(r)
EOF
)

if [[ -z "$WHEEL_PATHS" ]]; then
  echo "No wheel paths found. Exiting successfully."
  exit 0
fi

echo "Found wheel paths:"
echo "$WHEEL_PATHS"
echo

echo "Retrieving Databricks OIDC token..."

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OIDC_SCRIPT="$SCRIPT_DIR/get_databricks_oidc_token.sh"

if [[ ! -f "$OIDC_SCRIPT" ]]; then
  echo "ERROR: Missing OIDC token script: $OIDC_SCRIPT"
  exit 1
fi

export DATABRICKS_OIDC_TOKEN="$("$OIDC_SCRIPT")"

if [[ -z "$DATABRICKS_OIDC_TOKEN" ]]; then
  echo "ERROR: Failed to retrieve OIDC token"
  exit 1
fi

echo "OIDC token retrieved."
FAILED=0

echo "Checking wheel paths in Databricks Files API..."
echo

for WHEEL in $WHEEL_PATHS; do
  echo "Checking: $WHEEL"

  if OUTPUT=$(databricks fs ls "$WHEEL" 2>&1); then
    echo "  ✔ Exists"
  else
    EXIT_CODE=$?
    if echo "$OUTPUT" | grep -qi "permission denied"; then
      echo "  ⚠ Permission denied — skipping"
      echo "##vso[task.logissue type=warning]Permission denied for wheel: $WHEEL"
    else
      echo "  ✖ NOT FOUND"
      echo "##vso[task.logissue type=error]Missing wheel: $WHEEL"
      FAILED=1
    fi
  fi
  echo
done

if [[ "$FAILED" -eq 1 ]]; then
  echo "One or more wheels were missing."
  exit 1
fi

echo "All wheels validated successfully."
exit 0