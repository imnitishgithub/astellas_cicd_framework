#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
total_pass=0
total_fail=0
failed_suites=()

for test_file in "${SCRIPT_DIR}"/test_*.sh; do
  suite="$(basename "$test_file")"
  echo ""
  echo "━━ ${suite} ━━"
  bash "$test_file"
  rc=$?
  if [[ $rc -ne 0 ]]; then
    failed_suites+=("$suite")
  fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [[ ${#failed_suites[@]} -eq 0 ]]; then
  echo "All test suites passed."
else
  echo "FAILED suites (${#failed_suites[@]}):"
  for s in "${failed_suites[@]}"; do
    echo "  - $s"
  done
  exit 1
fi
