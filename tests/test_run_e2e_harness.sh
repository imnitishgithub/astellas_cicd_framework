#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/run_e2e_harness.sh"
FIXTURES="${_SCRIPT_DIR}/fixtures/e2e_harness"

# Each test sets up a temp PATH override so `az` and `curl` are mocked.
# The mock scripts read a script-state file written by the test to decide
# which response to return on each call.

setup_mocks() {
  MOCK_BIN="$(mktemp -d)"
  MOCK_STATE="${MOCK_BIN}/state"
  _ORIG_PATH="$PATH"
  : > "$MOCK_STATE"
  cat > "${MOCK_BIN}/az" <<EOF
#!/usr/bin/env bash
echo "az \$*" >> "${MOCK_STATE}.az_calls"
case "\$*" in
  *"pipelines run"*)
    cat "${FIXTURES}/queue_response.json"
    ;;
  *)
    echo "unexpected az call: \$*" >&2
    exit 99
    ;;
esac
EOF
  cat > "${MOCK_BIN}/curl" <<EOF
#!/usr/bin/env bash
echo "curl \$*" >> "${MOCK_STATE}.curl_calls"
# script under test picks fixture by reading "${MOCK_STATE}.next_timeline"
next="\$(cat "${MOCK_STATE}.next_timeline" 2>/dev/null || echo "succeeded")"
cat "${FIXTURES}/timeline_\${next}.json"
EOF
  chmod +x "${MOCK_BIN}/az" "${MOCK_BIN}/curl"
  export PATH="${MOCK_BIN}:${PATH}"
}

teardown_mocks() {
  export PATH="$_ORIG_PATH"
  rm -rf "$MOCK_BIN"
}

run_with_env() {
  env \
    CONSUMER_PIPELINE_ID=600 \
    CONSUMER_PROJECT="ENABLEMENTX Data Foundations and Platforms" \
    CONSUMER_ORG="https://dev.azure.com/Astellas-DigitalX" \
    FRAMEWORK_REF="feature/test" \
    BUNDLE_ID="e2e_12345" \
    SYSTEM_ACCESSTOKEN="fake-token" \
    POLL_INTERVAL_SECONDS=0 \
    POLL_TIMEOUT_SECONDS=10 \
    "$SCRIPT" "$@"
}

chmod +x "$SCRIPT"

echo "-- Happy path --"
setup_mocks
echo succeeded > "${MOCK_STATE}.next_timeline"
run_test "succeeded build returns 0" PASS run_with_env test/e2e_baseline
teardown_mocks

echo "-- Build fails --"
setup_mocks
echo failed > "${MOCK_STATE}.next_timeline"
run_test "failed build returns non-zero" FAIL run_with_env test/e2e_baseline
teardown_mocks

echo "-- Pending approval gets auto-approved --"
setup_mocks
# First call returns pending, second returns succeeded.
# We model this with a counter in the mock.
cat > "${MOCK_BIN}/curl" <<EOF
#!/usr/bin/env bash
echo "curl \$*" >> "${MOCK_STATE}.curl_calls"
COUNT_FILE="${MOCK_STATE}.curl_count"
COUNT="\$(cat "\${COUNT_FILE}" 2>/dev/null || echo 0)"
COUNT=\$((COUNT + 1))
echo "\$COUNT" > "\$COUNT_FILE"
case "\$*" in
  *PATCH*pipelines/approvals*)
    echo '{"value":[{"id":"approval-1","status":"approved"}]}'
    ;;
  *)
    if [[ "\$COUNT" -le 1 ]]; then
      cat "${FIXTURES}/timeline_pending_approval.json"
    else
      cat "${FIXTURES}/timeline_succeeded.json"
    fi
    ;;
esac
EOF
chmod +x "${MOCK_BIN}/curl"
run_test "pending approval is approved and build completes" PASS run_with_env test/e2e_destructive

# Verify PATCH was called
if grep -q 'PATCH.*pipelines/approvals' "${MOCK_STATE}.curl_calls"; then
  echo "  OK   | PATCH /pipelines/approvals was called"
  (( ++_PASS ))
else
  echo "  FAIL | PATCH /pipelines/approvals was NOT called"
  (( ++_FAIL ))
fi
teardown_mocks

echo "-- Partial stages: don't exit early --"
setup_mocks
# Mock returns mixed_partial twice, then succeeded
cat > "${MOCK_BIN}/curl" <<EOF
#!/usr/bin/env bash
echo "curl \$*" >> "${MOCK_STATE}.curl_calls"
COUNT_FILE="${MOCK_STATE}.curl_count"
COUNT="\$(cat "\${COUNT_FILE}" 2>/dev/null || echo 0)"
COUNT=\$((COUNT + 1))
echo "\$COUNT" > "\$COUNT_FILE"
if [[ "\$COUNT" -le 2 ]]; then
  cat "${FIXTURES}/timeline_mixed_partial.json"
else
  cat "${FIXTURES}/timeline_succeeded.json"
fi
EOF
chmod +x "${MOCK_BIN}/curl"
run_test "all stages required before terminal" PASS run_with_env test/e2e_baseline

# Confirm polling happened at least 3 times
COUNT="$(cat "${MOCK_STATE}.curl_count" 2>/dev/null || echo 0)"
if (( COUNT >= 3 )); then
  echo "  OK   | polled ${COUNT} times (expected >=3)"
  (( ++_PASS ))
else
  echo "  FAIL | polled only ${COUNT} times"
  (( ++_FAIL ))
fi
teardown_mocks

print_results
