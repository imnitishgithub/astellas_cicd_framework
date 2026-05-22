#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/run_e2e_harness.sh"
FIXTURES="${_SCRIPT_DIR}/fixtures/e2e_harness"

# Each test sets up a temp PATH override so `curl` is mocked. The mock routes
# by URL: `/runs?` is the queue POST, `/timeline?` is the polling GET.
# `az` is no longer used; an `az` mock that always errors guards against
# regression.

setup_mocks() {
  MOCK_BIN="$(mktemp -d)"
  MOCK_STATE="${MOCK_BIN}/state"
  _ORIG_PATH="$PATH"
  : > "$MOCK_STATE"
  cat > "${MOCK_BIN}/az" <<EOF
#!/usr/bin/env bash
echo "unexpected az call: \$*" >&2
exit 99
EOF
  cat > "${MOCK_BIN}/curl" <<EOF
#!/usr/bin/env bash
echo "curl \$*" >> "${MOCK_STATE}.curl_calls"
out_file=""
args=("\$@")
for i in "\${!args[@]}"; do
  if [[ "\${args[\$i]}" == "-o" ]]; then
    out_file="\${args[\$((i+1))]}"
  fi
done
case "\$*" in
  *"oauth2/v2.0/token"*)
    printf '{"access_token":"fake-sp-token","token_type":"Bearer","expires_in":3600}'
    ;;
  *"/runs?"*)
    if [[ -n "\${out_file}" ]]; then
      cat "${FIXTURES}/queue_response.json" > "\${out_file}"
      printf "200"
    else
      cat "${FIXTURES}/queue_response.json"
    fi
    ;;
  *"/timeline?"*)
    next="\$(cat "${MOCK_STATE}.next_timeline" 2>/dev/null || echo "succeeded")"
    cat "${FIXTURES}/timeline_\${next}.json"
    ;;
  *)
    echo "unexpected curl call: \$*" >&2
    exit 99
    ;;
esac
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
    ADO_SP_CLIENT_ID="fake-client-id" \
    ADO_SP_CLIENT_SECRET="fake-client-secret" \
    AZURE_TENANT_ID="fake-tenant-id" \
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

echo "-- Partial stages: don't exit early --"
setup_mocks
# Mock returns mixed_partial twice on timeline polls, then succeeded.
# Queue POST short-circuits to queue_response.json without touching the count.
cat > "${MOCK_BIN}/curl" <<EOF
#!/usr/bin/env bash
echo "curl \$*" >> "${MOCK_STATE}.curl_calls"
out_file=""
args=("\$@")
for i in "\${!args[@]}"; do
  if [[ "\${args[\$i]}" == "-o" ]]; then
    out_file="\${args[\$((i+1))]}"
  fi
done
case "\$*" in
  *"oauth2/v2.0/token"*)
    printf '{"access_token":"fake-sp-token","token_type":"Bearer","expires_in":3600}'
    ;;
  *"/runs?"*)
    if [[ -n "\${out_file}" ]]; then
      cat "${FIXTURES}/queue_response.json" > "\${out_file}"
      printf "200"
    else
      cat "${FIXTURES}/queue_response.json"
    fi
    ;;
  *"/timeline?"*)
    COUNT_FILE="${MOCK_STATE}.curl_count"
    COUNT="\$(cat "\${COUNT_FILE}" 2>/dev/null || echo 0)"
    COUNT=\$((COUNT + 1))
    echo "\$COUNT" > "\$COUNT_FILE"
    if [[ "\$COUNT" -le 2 ]]; then
      cat "${FIXTURES}/timeline_mixed_partial.json"
    else
      cat "${FIXTURES}/timeline_succeeded.json"
    fi
    ;;
  *)
    echo "unexpected curl call: \$*" >&2
    exit 99
    ;;
esac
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
