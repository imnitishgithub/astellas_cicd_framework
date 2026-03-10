#!/usr/bin/env bash
set -euo pipefail

# Upload a wheel file to a Databricks Unity Catalog volume.
# Usage: upload_wheel.sh <wheel_path> <volume_path>
#
# Requires OIDC environment variables:
#   DATABRICKS_AUTH_TYPE, DATABRICKS_HOST, DATABRICKS_CLIENT_ID,
#   SYSTEM_ACCESSTOKEN, SYSTEM_OIDCREQUESTURI

WHEEL_PATH="${1:?Usage: upload_wheel.sh <wheel_path> <volume_path>}"
VOLUME_PATH="${2:?Usage: upload_wheel.sh <wheel_path> <volume_path>}"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

for required_var in DATABRICKS_AUTH_TYPE DATABRICKS_CLIENT_ID SYSTEM_ACCESSTOKEN SYSTEM_OIDCREQUESTURI; do
  if [[ -z "${!required_var:-}" ]]; then
    echo "ERROR: ${required_var} is not set." >&2
    exit 1
  fi
done

# Refresh OIDC token
export DATABRICKS_OIDC_TOKEN
DATABRICKS_OIDC_TOKEN="$(bash "${SCRIPT_DIR}/get_databricks_oidc_token.sh")"

WHEEL_BASENAME=$(basename "$WHEEL_PATH")
TARGET="dbfs:${VOLUME_PATH}/${WHEEL_BASENAME}"

echo "Uploading ${WHEEL_BASENAME} to ${TARGET}"
databricks fs cp "$WHEEL_PATH" "$TARGET" --overwrite

echo "Upload complete."
