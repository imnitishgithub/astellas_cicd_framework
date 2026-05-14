#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/validate_approvers.sh"
chmod +x "$SCRIPT"

echo "── Checking required ADO environment variables ──"

if [[ -z "${SYSTEM_COLLECTIONURI:-}" ]]; then
  echo "ERROR: SYSTEM_COLLECTIONURI must be exported to run real API tests"
  exit 1
fi

if [[ -z "${SYSTEM_ACCESSTOKEN:-}" ]]; then
  echo "ERROR: SYSTEM_ACCESSTOKEN must be exported to run real API tests"
  exit 1
fi

echo "ADO environment OK"

# Helper: create APPROVERS file
make_approvers() {
  local dir="${TEST_TMP}/$1"
  mkdir -p "$dir"
  printf '%s\n' "${@:2}" > "$dir/APPROVERS"
}

echo "── Valid APPROVERS file (real API lookup) ──"

REAL_REQ="A4052032@astellas.com"
REAL_OPT="A4052032@astellas.com"
REAL_PRD="A4052032@astellas.com"

make_approvers case1 \
  "# REQUIRED PULL REQUEST APPROVER(S)" \
  "$REAL_REQ" \
  "# OPTIONAL PULL REQUEST APPROVER(S)" \
  "$REAL_OPT" \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "$REAL_PRD"

run_test_match "valid file with real ADO identities" PASS "PASS: ${REAL_REQ} is a valid ADO identity" \
  "$SCRIPT" "${TEST_TMP}/case1"

echo "── Missing headers ──"

make_approvers case2 \
  "# REQUIRED PULL REQUEST APPROVER(S)" \
  "$REAL_REQ" \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "$REAL_PRD"

run_test_match "missing OPTIONAL header" FAIL "Missing or misspelled header: '# OPTIONAL PULL REQUEST APPROVER(S)'" \
  "$SCRIPT" "${TEST_TMP}/case2"

echo "── Empty sections ──"

make_approvers case3 \
  "# REQUIRED PULL REQUEST APPROVER(S)" \
  "" \
  "# OPTIONAL PULL REQUEST APPROVER(S)" \
  "$REAL_OPT" \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "$REAL_PRD"

run_test_match "empty REQUIRED section" FAIL "The 'REQUIRED PULL REQUEST APPROVER(S)' section is empty" \
  "$SCRIPT" "${TEST_TMP}/case3"

echo "── Invalid ADO identity ──"

make_approvers case4 \
  "# REQUIRED PULL REQUEST APPROVER(S)" \
  "this-user-does-not-exist@astellas.com" \
  "# OPTIONAL PULL REQUEST APPROVER(S)" \
  "$REAL_OPT" \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "$REAL_PRD"

run_test_match "invalid identity fails" FAIL "Invalid REQUIRED PULL REQUEST APPROVER(S) entry" \
  "$SCRIPT" "${TEST_TMP}/case4"

echo "── Explicit path ──"

mkdir -p "${TEST_TMP}/case5/sub"
printf '%s\n' \
  "# REQUIRED PULL REQUEST APPROVER(S)" \
  "$REAL_REQ" \
  "# OPTIONAL PULL REQUEST APPROVER(S)" \
  "$REAL_OPT" \
  "# PRODUCTION DEPLOYMENT APPROVER(S)" \
  "$REAL_PRD" \
  > "${TEST_TMP}/case5/sub/APPROVERS"

run_test_match "explicit path works" PASS "PASS: APPROVERS file path provided and file exists" \
  "$SCRIPT" "${TEST_TMP}/case5" "${TEST_TMP}/case5/sub/APPROVERS"

echo "── Case insensitivity ──"

make_approvers case6 \
  "# required pull request approver(s)" \
  "$REAL_REQ" \
  "# optional pull request approver(s)" \
  "$REAL_OPT" \
  "# production deployment approver(s)" \
  "$REAL_PRD"

run_test_match "lowercase headers accepted" PASS "PASS: Header 'REQUIRED PULL REQUEST APPROVER(S)' found" \
  "$SCRIPT" "${TEST_TMP}/case6"

echo "── Print results ──"
print_results
