#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/run_bundle_command.sh"
chmod +x "$SCRIPT"

# These tests exercise the argument validation and env-var guard layer.
# They intentionally do NOT set Databricks env vars, so they will fail
# before hitting any real infrastructure.

echo "── Argument validation ──"

run_test_match "no args shows usage"             FAIL "Usage" \
  "$SCRIPT"

run_test_match "one arg shows usage"             FAIL "Usage" \
  "$SCRIPT" validate

run_test_match "unknown command rejected"        FAIL "Unsupported command" \
  env DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  "$SCRIPT" destroy dev "${TEST_TMP}"

run_test_match "run with only 3 args rejected"   FAIL "requires" \
  "$SCRIPT" run dev "${TEST_TMP}"

echo "── Environment variable guards ──"

run_test_match "missing DATABRICKS_AUTH_TYPE"     FAIL "DATABRICKS_AUTH_TYPE" \
  env -u DATABRICKS_AUTH_TYPE -u DATABRICKS_CLIENT_ID -u SYSTEM_ACCESSTOKEN -u SYSTEM_OIDCREQUESTURI \
  "$SCRIPT" validate dev "${TEST_TMP}"

run_test_match "wrong auth type rejected"        FAIL "must be 'env-oidc'" \
  env DATABRICKS_AUTH_TYPE=pat DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  "$SCRIPT" validate dev "${TEST_TMP}"

run_test_match "missing CLIENT_ID"               FAIL "DATABRICKS_CLIENT_ID" \
  env DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID= SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  "$SCRIPT" validate dev "${TEST_TMP}"

echo "── Bundle dir validation ──"

run_test_match "nonexistent bundle_dir rejected"  FAIL "does not exist" \
  env DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  "$SCRIPT" validate dev "${TEST_TMP}/no_such_dir"

print_results
