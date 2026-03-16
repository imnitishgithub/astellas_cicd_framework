#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/resolve_prd_approvers.sh"
chmod +x "$SCRIPT"

# Helper: create an APPROVERS file with given content, run the script, return output.
make_approvers() {
  local dir="${TEST_TMP}/$1"
  mkdir -p "$dir"
  printf '%s\n' "${@:2}" > "$dir/APPROVERS"
}

echo "── Valid APPROVERS files ──"

make_approvers case1 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "user1@astellas.com" \
  "user2@astellas.com"
run_test_match "two approvers" PASS "user1@astellas.com,user2@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case1"

make_approvers case2 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "solo@astellas.com"
run_test_match "single approver" PASS "solo@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case2"

make_approvers case3 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "" \
  "user1@astellas.com" \
  "# this is a comment" \
  "user2@astellas.com" \
  "" \
  "user3@astellas.com"
run_test_match "blank lines and comments skipped" PASS "user1@astellas.com,user2@astellas.com,user3@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case3"

make_approvers case4 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "dup@astellas.com" \
  "dup@astellas.com" \
  "other@astellas.com"
run_test_match "duplicates removed" PASS "dup@astellas.com,other@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case4"

echo "── Multiple sections ──"

make_approvers case5 \
  "# NON-PRODUCTION DEPLOYMENT APPROVER(S)" \
  "wrong@astellas.com" \
  "" \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "correct@astellas.com"
run_test_match "only prd section collected" PASS "correct@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case5"

make_approvers case6 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "prd@astellas.com" \
  "" \
  "# NON-PRODUCTION DEPLOYMENT APPROVER(S)" \
  "nonprd@astellas.com"
run_test_match "stops collecting at next section" PASS "prd@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case6"

echo "── Error cases ──"

make_approvers case7 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)"
# empty section — no approvers after header
run_test_match "empty section fails" FAIL "No approvers found" \
  "$SCRIPT" "${TEST_TMP}/case7"

make_approvers case8 \
  "# SOME OTHER HEADER" \
  "nobody@astellas.com"
run_test_match "wrong section header fails" FAIL "No approvers found" \
  "$SCRIPT" "${TEST_TMP}/case8"

run_test_match "missing APPROVERS file fails" FAIL "APPROVERS file not found" \
  "$SCRIPT" "${TEST_TMP}/nonexistent"

run_test_match "explicit bad path fails" FAIL "does not exist" \
  "$SCRIPT" "${TEST_TMP}" "${TEST_TMP}/no_such_file"

echo "── Case insensitivity ──"

make_approvers case9 \
  "# production deployment approver(s)" \
  "lower@astellas.com"
run_test_match "lowercase header works" PASS "lower@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case9"

make_approvers case10 \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "  spaced@astellas.com  "
run_test_match "leading/trailing whitespace trimmed" PASS "spaced@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case10"

echo "── Multi-project (explicit path) ──"

mkdir -p "${TEST_TMP}/case11/alpha"
printf '%s\n' "# PRODUCTION DEPLOYMENT APPROVER(S)" "alpha@astellas.com" > "${TEST_TMP}/case11/alpha/APPROVERS"
run_test_match "explicit approvers path" PASS "alpha@astellas.com" \
  "$SCRIPT" "${TEST_TMP}/case11" "${TEST_TMP}/case11/alpha/APPROVERS"

print_results
