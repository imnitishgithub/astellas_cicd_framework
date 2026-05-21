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

echo "── BUNDLE_AUTO_APPROVE handling ──"

stub_dir="${TEST_TMP}/stub"
mkdir -p "${stub_dir}"

# Stub the databricks binary so it echoes its argv instead of calling out.
cat > "${stub_dir}/databricks" <<'STUB'
#!/usr/bin/env bash
echo "DATABRICKS_STUB_CALL: $*"
STUB
chmod +x "${stub_dir}/databricks"

# Stub the OIDC token helper (the wrapper script unconditionally invokes it).
cat > "${stub_dir}/get_databricks_oidc_token.sh" <<'STUB'
#!/usr/bin/env bash
echo "fake-token"
STUB
chmod +x "${stub_dir}/get_databricks_oidc_token.sh"

# Copy the real script next to its stubbed helper so its relative lookup hits the stub.
cp "${SCRIPT}" "${stub_dir}/run_bundle_command.sh"
chmod +x "${stub_dir}/run_bundle_command.sh"

# A valid bundle_dir is required (the script cd's into it).
mkdir -p "${TEST_TMP}/bundle_dir"

run_test_match "auto-approve flag passed when BUNDLE_AUTO_APPROVE=true" PASS "--auto-approve" \
  env PATH="${stub_dir}:$PATH" \
      DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
      BUNDLE_AUTO_APPROVE=true \
      "${stub_dir}/run_bundle_command.sh" deploy dev "${TEST_TMP}/bundle_dir"

# ADO runtime expressions emit capitalized True/False; verify case-insensitive accept.
run_test_match "auto-approve flag passed when BUNDLE_AUTO_APPROVE=True" PASS "--auto-approve" \
  env PATH="${stub_dir}:$PATH" \
      DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
      BUNDLE_AUTO_APPROVE=True \
      "${stub_dir}/run_bundle_command.sh" deploy dev "${TEST_TMP}/bundle_dir"

# Negative case: env var not set, no --auto-approve in argv. helpers.sh has no
# run_test_no_match, so do it inline.
output_unset=$(env PATH="${stub_dir}:$PATH" \
  DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  "${stub_dir}/run_bundle_command.sh" deploy dev "${TEST_TMP}/bundle_dir" 2>&1) || true

if [[ "$output_unset" != *"DATABRICKS_STUB_CALL: bundle deploy"* ]]; then
  echo "  FAIL | env unset: deploy call did not reach the stub"
  echo "         ${output_unset}"
  _FAIL=$((_FAIL + 1))
elif [[ "$output_unset" == *"--auto-approve"* ]]; then
  echo "  FAIL | env unset: --auto-approve should be absent"
  echo "         ${output_unset}"
  _FAIL=$((_FAIL + 1))
else
  echo "  OK   | env unset: --auto-approve absent"
  _PASS=$((_PASS + 1))
fi

# Explicit BUNDLE_AUTO_APPROVE=false also keeps the flag off.
output_false=$(env PATH="${stub_dir}:$PATH" \
  DATABRICKS_AUTH_TYPE=env-oidc DATABRICKS_CLIENT_ID=x SYSTEM_ACCESSTOKEN=x SYSTEM_OIDCREQUESTURI=x \
  BUNDLE_AUTO_APPROVE=false \
  "${stub_dir}/run_bundle_command.sh" deploy dev "${TEST_TMP}/bundle_dir" 2>&1) || true

if [[ "$output_false" == *"--auto-approve"* ]]; then
  echo "  FAIL | env false: --auto-approve should be absent"
  echo "         ${output_false}"
  _FAIL=$((_FAIL + 1))
else
  echo "  OK   | env false: --auto-approve absent"
  _PASS=$((_PASS + 1))
fi

print_results
