#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/get_databricks_oidc_token.sh"
chmod +x "$SCRIPT"

echo "── Environment variable guards ──"

run_test_match "missing SYSTEM_ACCESSTOKEN"     FAIL "SYSTEM_ACCESSTOKEN" \
  env -u SYSTEM_ACCESSTOKEN -u SYSTEM_OIDCREQUESTURI \
  "$SCRIPT"

run_test_match "missing SYSTEM_OIDCREQUESTURI"  FAIL "SYSTEM_OIDCREQUESTURI" \
  env SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI= \
  "$SCRIPT"

run_test_match "both missing"                   FAIL "SYSTEM_ACCESSTOKEN" \
  env SYSTEM_ACCESSTOKEN= SYSTEM_OIDCREQUESTURI= \
  "$SCRIPT"

print_results
