#!/usr/bin/env bash
source "$(dirname "$0")/helpers.sh"

SCRIPT="${SCRIPTS_DIR}/validate_framework_pin.sh"
chmod +x "$SCRIPT"

# Helper: create a pipeline file with given content
make_pipeline() {
  local dir="${TEST_TMP}/$1"
  mkdir -p "$dir"
  printf '%s\n' "${@:2}" > "$dir/azure-pipelines.yml"
}

echo "── Valid framework pin ──"

make_pipeline case1 \
  "resources:" \
  "  repositories:" \
  "    - repository: cicdFramework" \
  "      type: git" \
  "      ref: refs/tags/v1.2.3"

run_test_match "valid framework ref" PASS "Framework ref is valid" \
  "$SCRIPT" "${TEST_TMP}/case1/azure-pipelines.yml"

echo "── Missing cicdFramework repository ──"

make_pipeline case2 \
  "resources:" \
  "  repositories:" \
  "    - repository: somethingElse" \
  "      ref: refs/tags/v1.0.0"

run_test_match "missing repository block" FAIL "No framework ref found" \
  "$SCRIPT" "${TEST_TMP}/case2/azure-pipelines.yml"

echo "── Missing ref inside cicdFramework ──"

make_pipeline case3 \
  "resources:" \
  "  repositories:" \
  "    - repository: cicdFramework" \
  "      type: git"

run_test_match "missing ref" FAIL "No framework ref found" \
  "$SCRIPT" "${TEST_TMP}/case3/azure-pipelines.yml"

echo "── Invalid ref format ──"

make_pipeline case4 \
  "resources:" \
  "  repositories:" \
  "    - repository: cicdFramework" \
  "      ref: main"

run_test_match "invalid ref" FAIL "Invalid framework ref" \
  "$SCRIPT" "${TEST_TMP}/case4/azure-pipelines.yml"

echo "── Comments and whitespace ──"

make_pipeline case5 \
  "resources:" \
  "  repositories:" \
  "    - repository: cicdFramework" \
  "      # comment" \
  "      ref:   \"refs/tags/v9.9.9\"   "

run_test_match "whitespace and quotes handled" PASS "Framework ref is valid" \
  "$SCRIPT" "${TEST_TMP}/case5/azure-pipelines.yml"

echo "── Multiple repositories ──"

make_pipeline case6 \
  "resources:" \
  "  repositories:" \
  "    - repository: otherRepo" \
  "      ref: refs/tags/v1.0.0" \
  "    - repository: cicdFramework" \
  "      ref: refs/tags/v2.0.0"

run_test_match "multiple repos" PASS "Found framework ref: refs/tags/v2.0.0" \
  "$SCRIPT" "${TEST_TMP}/case6/azure-pipelines.yml"

echo "── Explicit pipeline path ──"

mkdir -p "${TEST_TMP}/case7/sub"
printf '%s\n' \
  "resources:" \
  "  repositories:" \
  "    - repository: cicdFramework" \
  "      ref: refs/tags/v3.3.3" \
  > "${TEST_TMP}/case7/sub/pipeline.yml"

run_test_match "explicit path works" PASS "Framework ref is valid" \
  "$SCRIPT" "${TEST_TMP}/case7/sub/pipeline.yml"

echo "── Missing pipeline file ──"

run_test_match "missing pipeline file" FAIL "Pipeline file not found" \
  "$SCRIPT" "${TEST_TMP}/nope.yml"

echo "── Print results ──"
print_results
