#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/setup_python.sh"
chmod +x "$SCRIPT"

# Only test arg validation — phase 1 (toolcache) requires actual agent infra.

echo "── Argument validation ──"

run_test_match "no args fails"   FAIL "tools directory not provided" \
  env -u AGENT_TOOLSDIRECTORY \
  "$SCRIPT"

echo "── pythonVersion lookup ──"

run_test_match "invalid pythonVersion fails"   FAIL "unsupported pythonVersion" \
  env AGENT_TOOLSDIRECTORY=/tmp/_t \
  "$SCRIPT" /tmp/_t "" "3.99"

run_test_match "pythonVersion=3.11 resolves to 3.11.x" PASS "py_ver=3.11" \
  env AGENT_TOOLSDIRECTORY=/tmp/_t LOOKUP_ONLY=1 \
  "$SCRIPT" /tmp/_t "" "3.11"

run_test_match "pythonVersion=3.12 resolves to 3.12.x" PASS "py_ver=3.12" \
  env AGENT_TOOLSDIRECTORY=/tmp/_t LOOKUP_ONLY=1 \
  "$SCRIPT" /tmp/_t "" "3.12"

run_test_match "no pythonVersion defaults to 3.12" PASS "py_ver=3.12" \
  env AGENT_TOOLSDIRECTORY=/tmp/_t LOOKUP_ONLY=1 \
  "$SCRIPT" /tmp/_t ""

print_results
