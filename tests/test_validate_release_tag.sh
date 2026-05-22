#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/validate_release_tag.sh"
chmod +x "$SCRIPT"

# Set up a temp git repo with tags for ordering tests.
git init -q "${TEST_TMP}/repo"
git -C "${TEST_TMP}/repo" config user.email "ci@astellas.com"
git -C "${TEST_TMP}/repo" config user.name "ci"
git -C "${TEST_TMP}/repo" commit --allow-empty -q -m "init"
git -C "${TEST_TMP}/repo" tag release/20260301.1
git -C "${TEST_TMP}/repo" tag release/20260301.2
git -C "${TEST_TMP}/repo" tag release/20260310.1
git -C "${TEST_TMP}/repo" tag release/alpha/20260301.1
git -C "${TEST_TMP}/repo" tag release/alpha/20260305.1
git -C "${TEST_TMP}/repo" tag release/beta/20260310.1
cd "${TEST_TMP}/repo"

echo "── Format validation ──"
run_test "valid single-project"              PASS "$SCRIPT" refs/tags/release/20260315.1
run_test "valid multi-project (alpha)"       PASS "$SCRIPT" refs/tags/release/alpha/20260315.1 alpha
run_test "valid high sequence"               PASS "$SCRIPT" refs/tags/release/20260315.15
run_test "missing sequence (bare date)"      FAIL "$SCRIPT" refs/tags/release/20260301
run_test "sequence is 0"                     FAIL "$SCRIPT" refs/tags/release/20260301.0
run_test "bad month 13"                      FAIL "$SCRIPT" refs/tags/release/20261301.1
run_test "bad month 00"                      FAIL "$SCRIPT" refs/tags/release/20260001.1
run_test "bad day 32"                        FAIL "$SCRIPT" refs/tags/release/20260332.1
run_test "bad day 00"                        FAIL "$SCRIPT" refs/tags/release/20260100.1
run_test "not calver (garbage)"              FAIL "$SCRIPT" refs/tags/release/garbage
run_test "old v* format"                     FAIL "$SCRIPT" refs/tags/release/v1.0.0
run_test "too few date digits (7)"           FAIL "$SCRIPT" refs/tags/release/2026031.1
run_test "too many date digits (9)"          FAIL "$SCRIPT" refs/tags/release/202603011.1
run_test "no argument"                       FAIL "$SCRIPT"

echo "── Ordering validation ──"
run_test "newer date than latest"            PASS "$SCRIPT" refs/tags/release/20260315.1
run_test "same date higher seq"              PASS "$SCRIPT" refs/tags/release/20260310.2
run_test "same date same seq (self)"         PASS "$SCRIPT" refs/tags/release/20260310.1
run_test "same date lower seq"               FAIL "$SCRIPT" refs/tags/release/20260301.1
run_test "older date"                        FAIL "$SCRIPT" refs/tags/release/20260101.1

echo "── Multi-project ordering ──"
run_test "alpha: newer date"                 PASS "$SCRIPT" refs/tags/release/alpha/20260310.1 alpha
run_test "alpha: same date higher seq"       PASS "$SCRIPT" refs/tags/release/alpha/20260305.2 alpha
run_test "alpha: older date"                 FAIL "$SCRIPT" refs/tags/release/alpha/20260301.1 alpha
run_test "alpha not compared to beta"        PASS "$SCRIPT" refs/tags/release/alpha/20260306.1 alpha
run_test "first release (new project)"       PASS "$SCRIPT" refs/tags/release/gamma/20260101.1 gamma

print_results
