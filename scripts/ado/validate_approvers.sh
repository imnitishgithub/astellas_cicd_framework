#!/usr/bin/env bash
set -euo pipefail

repo_root="${1:-.}"
approvers_path="${2:-}"

echo "=== STEP 1: Checking ADO environment ==="

if [[ -z "${SYSTEM_COLLECTIONURI:-}" ]]; then
  echo "##vso[task.logissue type=error]Missing ADO organization (SYSTEM_COLLECTIONURI not set)"
  exit 1
fi
echo "PASS: ADO organization detected: $SYSTEM_COLLECTIONURI"

echo ""
echo "=== STEP 2: Checking APPROVERS file ==="

if [[ -z "${approvers_path}" ]]; then
  if [[ -f "${repo_root}/APPROVERS" ]]; then
    approvers_path="${repo_root}/APPROVERS"
    echo "PASS: APPROVERS file found at ${approvers_path}"
  else
    echo "##vso[task.logissue type=error]APPROVERS file not found at ${repo_root}/APPROVERS"
    exit 1
  fi
else
  if [[ -f "${approvers_path}" ]]; then
    echo "PASS: APPROVERS file path provided and file exists: ${approvers_path}"
  else
    echo "##vso[task.logissue type=error]APPROVERS file path provided but file does NOT exist: ${approvers_path}"
    exit 1
  fi
fi

echo ""
echo "=== STEP 3: Validating required headers ==="

declare -A header_patterns=(
  ["REQUIRED PULL REQUEST APPROVER(S)"]="^#[[:space:]]*required[[:space:]]+pull[[:space:]]+request[[:space:]]+approver\\(s\\)[[:space:]]*$"
  ["OPTIONAL PULL REQUEST APPROVER(S)"]="^#[[:space:]]*optional[[:space:]]+pull[[:space:]]+request[[:space:]]+approver\\(s\\)[[:space:]]*$"
  ["PRODUCTION DEPLOYMENT APPROVER(S)"]="^#[[:space:]]*production[[:space:]]+deployment[[:space:]]+approver\\(s\\)[[:space:]]*$"
)

missing_header=0

for header in "${!header_patterns[@]}"; do
  pattern="${header_patterns[$header]}"

  if grep -iEq "${pattern}" "${approvers_path}"; then
    echo "PASS: Header '${header}' found"
  else
    echo "##vso[task.logissue type=error]Missing or misspelled header: '# ${header}'"
    missing_header=1
  fi
done

if [[ "$missing_header" -ne 0 ]]; then
  echo "##vso[task.logissue type=error]Header validation failed."
  exit 1
fi

echo ""
echo "=== STEP 4: Extracting approver sections ==="

extract_section() {
  local section_regex="$1"
  local file="$2"
  awk -v regex="$section_regex" '
    BEGIN { in_section = 0 }
    {
      orig_line = NR
      line = $0
      sub(/\r$/, "", line)
      lower = tolower(line)
      if (lower ~ /^#[[:space:]]*[a-z0-9 _-]+approver\(s\)[[:space:]]*$/) {
        if (lower ~ regex) {
          in_section = 1
        } else {
          in_section = 0
        }
        next
      }
      if (in_section == 1) {
        if (line ~ /^[[:space:]]*$/) next
        if (line ~ /^[[:space:]]*#/) next
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
        if (line != "") print orig_line "|" line
      }
    }
  ' "$file"
}

prd_approvers="$(extract_section "^#[[:space:]]*production[[:space:]]+deployment[[:space:]]+approver" "${approvers_path}")"
req_pr_approvers="$(extract_section "^#[[:space:]]*required[[:space:]]+pull[[:space:]]+request[[:space:]]+approver" "${approvers_path}")"
opt_pr_approvers="$(extract_section "^#[[:space:]]*optional[[:space:]]+pull[[:space:]]+request[[:space:]]+approver" "${approvers_path}")"

echo "PASS: Sections extracted"

echo ""
echo "=== STEP 5: Checking required & production sections are not empty ==="

check_section_not_empty() {
  local section_name="$1"
  local section_data="$2"

  local count
  count=$(echo "${section_data}" | grep -v '^[[:space:]]*$' | wc -l | tr -d ' ')
  if [[ "$count" -eq 0 ]]; then
    echo "##vso[task.logissue type=error]The '${section_name}' section is empty."
    exit 1
  else
    echo "PASS: '${section_name}' contains ${count} approver(s)"
  fi
}

check_section_not_empty "REQUIRED PULL REQUEST APPROVER(S)" "${req_pr_approvers}"
check_section_not_empty "PRODUCTION DEPLOYMENT APPROVER(S)" "${prd_approvers}"

echo ""
echo "=== STEP 6: Validating approver identities ==="

ORG="Astellas-DigitalX"
API_VERSION="7.1"
invalid_found=0

validate_group() {
  local group_name="$1"
  local users="$2"

  echo ""
  echo "--- Validating ${group_name} ---"

  local i=0
  while IFS= read -r entry; do
    i=$((i + 1))
    local orig_line="${entry%%|*}"
    local user_raw="${entry#*|}"
    local user_clean
    user_clean=$(echo "$user_raw" | xargs | tr '[:upper:]' '[:lower:]')
    echo "Validating ${group_name} entry #${i} (line ${orig_line}): ${user_raw}"
    response=$(curl -s \
      -H "Authorization: Bearer $SYSTEM_ACCESSTOKEN" \
      "https://vssps.dev.azure.com/${ORG}/_apis/identities?searchFilter=MailAddress&filterValue=${user_clean}&api-version=${API_VERSION}")
    count=$(echo "$response" | jq '.count')
    if [[ "$count" -eq 0 ]]; then
      echo "##vso[task.logissue type=error]Invalid ${group_name} entry #${i}: '${user_raw}'"
      invalid_found=1
    else
      echo "PASS: ${user_raw} is a valid ADO identity"
    fi
  done <<< "${users}"
}

validate_group "PRODUCTION DEPLOYMENT APPROVER(S)" "${prd_approvers}"
validate_group "REQUIRED PULL REQUEST APPROVER(S)" "${req_pr_approvers}"
if [[ -z "${opt_pr_approvers//[[:space:]]/}" ]]; then
  echo "PASS: OPTIONAL PULL REQUEST APPROVER(S) section is empty (allowed)"
else
  validate_group "OPTIONAL PULL REQUEST APPROVER(S)" "${opt_pr_approvers}"
fi

if [[ "$invalid_found" -ne 0 ]]; then
  echo "##vso[task.logissue type=error]Approver validation failed."
  exit 1
fi