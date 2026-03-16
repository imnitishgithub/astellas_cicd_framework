#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/setup_python.sh"
chmod +x "$SCRIPT"

# Only test arg validation — phase 1 (toolcache) requires actual agent infra.

echo "── Argument validation ──"

run_test_match "no args fails"   FAIL "tools directory not provided" \
  env -u AGENT_TOOLSDIRECTORY \
  "$SCRIPT"

print_results
