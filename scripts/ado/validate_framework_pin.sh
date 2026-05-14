#!/usr/bin/env bash
set -euo pipefail

PIPELINE_FILE="${1:-azure-pipelines.yml}"

echo "Checking framework ref in: ${PIPELINE_FILE}"

if [[ ! -f "$PIPELINE_FILE" ]]; then
  echo "ERROR: Pipeline file not found: $PIPELINE_FILE"
  exit 1
fi

FRAMEWORK_REF=$(
  awk '
    $0 ~ /^[[:space:]]*-?[[:space:]]*repository:[[:space:]]*cicdFramework/ { in_block=1; next }
    in_block && $0 ~ /^[[:space:]]*#/ { next }
    in_block && match($0, /^[[:space:]]*ref:[[:space:]]*"?([^"]*)"?/, m) {
      print m[1]
      exit
    }
  ' "$PIPELINE_FILE"
)

if [[ -z "${FRAMEWORK_REF}" ]]; then
  echo "ERROR: No framework ref found under resources.repositories for cicdFramework"
  echo "Expected: ref: refs/tags/v*"
  echo "Found: <none>"
  exit 1
fi

echo "Found framework ref: ${FRAMEWORK_REF}"

if [[ ! "${FRAMEWORK_REF}" =~ ^refs/tags/v[0-9].* ]]; then
  echo "ERROR: Invalid framework ref."
  echo "Expected: refs/tags/v*"
  echo "Found: ${FRAMEWORK_REF}"
  exit 1
fi

echo "Framework ref is valid (release tag)."
