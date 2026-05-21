#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/parse_bundle_plan.sh"
FIXTURES_DIR="$(dirname "$0")/fixtures"
chmod +x "$SCRIPT" 2>/dev/null || true

echo "── Non-destructive plan ──"

run_test_match "non-destructive: destructive=false" PASS "variable=destructive;isOutput=true]false" \
  "$SCRIPT" "${FIXTURES_DIR}/bundle_plan_nondestructive.txt"

run_test_match "non-destructive: planSummary empty" PASS "variable=planSummary;isOutput=true]" \
  "$SCRIPT" "${FIXTURES_DIR}/bundle_plan_nondestructive.txt"

echo "── Destructive plan ──"

run_test_match "destructive: destructive=true" PASS "variable=destructive;isOutput=true]true" \
  "$SCRIPT" "${FIXTURES_DIR}/bundle_plan_destructive.txt"

run_test_match "destructive: planSummary contains delete jobs line" PASS "delete jobs." \
  "$SCRIPT" "${FIXTURES_DIR}/bundle_plan_destructive.txt"

echo "── Truncation ──"

run_test_match "large destructive: contains truncation marker" PASS "(5 more, see Plan job log)" \
  "$SCRIPT" "${FIXTURES_DIR}/bundle_plan_destructive_large.txt"

print_results
