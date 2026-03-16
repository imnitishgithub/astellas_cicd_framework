#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/upload_wheel.sh"
chmod +x "$SCRIPT"

echo "── Argument validation ──"

run_test_match "no args fails"          FAIL "Usage" \
  env -u DATABRICKS_AUTH_TYPE -u DATABRICKS_CLIENT_ID -u SYSTEM_ACCESSTOKEN -u SYSTEM_OIDCREQUESTURI \
  "$SCRIPT"

run_test_match "one arg fails"          FAIL "Usage" \
  env -u DATABRICKS_AUTH_TYPE -u DATABRICKS_CLIENT_ID -u SYSTEM_ACCESSTOKEN -u SYSTEM_OIDCREQUESTURI \
  "$SCRIPT" /some/wheel.whl

echo "── Environment variable guards ──"

run_test_match "missing DATABRICKS_AUTH_TYPE"   FAIL "DATABRICKS_AUTH_TYPE" \
  env -u DATABRICKS_AUTH_TYPE -u DATABRICKS_CLIENT_ID -u SYSTEM_ACCESSTOKEN -u SYSTEM_OIDCREQUESTURI \
  "$SCRIPT" /some/wheel.whl /Volumes/path

run_test_match "missing CLIENT_ID"              FAIL "DATABRICKS_CLIENT_ID" \
  env DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID= SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  "$SCRIPT" /some/wheel.whl /Volumes/path

run_test_match "missing SYSTEM_ACCESSTOKEN"     FAIL "SYSTEM_ACCESSTOKEN" \
  env DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN= SYSTEM_OIDCREQUESTURI=x \
  "$SCRIPT" /some/wheel.whl /Volumes/path

run_test_match "missing SYSTEM_OIDCREQUESTURI"  FAIL "SYSTEM_OIDCREQUESTURI" \
  env DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI= \
  "$SCRIPT" /some/wheel.whl /Volumes/path

print_results
