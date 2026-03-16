#!/usr/bin/env bash
# Shared test helpers for framework shell script tests.
#
# Source this file at the top of each test_*.sh file:
#   source "$(dirname "$0")/helpers.sh"

set -euo pipefail

_PASS=0
_FAIL=0
_SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${_SCRIPT_DIR}/.." && pwd)"
SCRIPTS_DIR="${REPO_ROOT}/scripts/ado"

# Create a shared temp directory, cleaned up on exit.
TEST_TMP="$(mktemp -d)"
trap 'rm -rf "$TEST_TMP"' EXIT

run_test() {
  local desc="$1" expect="$2"
  shift 2

  local output rc
  output=$("$@" 2>&1) && rc=0 || rc=$?

  if [[ "$expect" == "PASS" && $rc -eq 0 ]]; then
    echo "  OK   | $desc"
    (( ++_PASS ))
  elif [[ "$expect" == "FAIL" && $rc -ne 0 ]]; then
    echo "  OK   | $desc"
    (( ++_PASS ))
  else
    echo "  FAIL | $desc (expected=$expect rc=$rc)"
    echo "         $output"
    (( ++_FAIL ))
  fi
}

# Like run_test but also checks that stdout/stderr contains a substring.
run_test_match() {
  local desc="$1" expect="$2" match="$3"
  shift 3

  local output rc
  output=$("$@" 2>&1) && rc=0 || rc=$?
  local rc_ok=false match_ok=false

  [[ "$expect" == "PASS" && $rc -eq 0 ]] && rc_ok=true || true
  [[ "$expect" == "FAIL" && $rc -ne 0 ]] && rc_ok=true || true

  [[ "$output" == *"$match"* ]] && match_ok=true || true

  if $rc_ok && $match_ok; then
    echo "  OK   | $desc"
    (( ++_PASS ))
  elif ! $rc_ok; then
    echo "  FAIL | $desc (expected=$expect rc=$rc)"
    echo "         $output"
    (( ++_FAIL ))
  else
    echo "  FAIL | $desc (output missing: '$match')"
    echo "         $output"
    (( ++_FAIL ))
  fi
}

print_results() {
  local label="${1:-$(basename "$0")}"
  echo ""
  echo "  ${label}: ${_PASS} passed, ${_FAIL} failed"
  return $_FAIL
}
