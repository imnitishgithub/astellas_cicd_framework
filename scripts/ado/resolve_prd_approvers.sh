#!/usr/bin/env bash
set -euo pipefail

repo_root="${1:-.}"
approvers_path="${2:-}"

if [[ -z "${approvers_path}" ]]; then
  if [[ -f "${repo_root}/APPROVERS" ]]; then
    approvers_path="${repo_root}/APPROVERS"
  else
    echo "ERROR: APPROVERS file not found. Expected ${repo_root}/APPROVERS." >&2
    exit 1
  fi
fi

if [[ ! -f "${approvers_path}" ]]; then
  echo "ERROR: Approvers file path does not exist: ${approvers_path}" >&2
  exit 1
fi

# Expected section format in APPROVERS:
#   # PRODUCTION DEPLOYMENT APPROVER(S)
#   user1@astellas.com
#   group-or-user@astellas.com
prd_approvers="$(
  awk '
    BEGIN { in_prd_section = 0 }
    {
      line = $0
      sub(/\r$/, "", line)
      lower = tolower(line)

      # Section headers end with APPROVER(S). We only collect entries from PRODUCTION DEPLOYMENT section.
      if (lower ~ /^#[[:space:]]*[a-z0-9 _-]+approver\(s\)[[:space:]]*$/) {
        if (lower ~ /^#[[:space:]]*production[[:space:]]+deployment[[:space:]]+approver\(s\)[[:space:]]*$/) {
          in_prd_section = 1
        } else {
          in_prd_section = 0
        }
        next
      }

      if (in_prd_section == 1) {
        if (line ~ /^[[:space:]]*$/) next
        if (line ~ /^[[:space:]]*#/) next
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
        if (line != "") print line
      }
    }
  ' "${approvers_path}" | awk '!seen[$0]++'
)"

if [[ -z "${prd_approvers}" ]]; then
  echo "ERROR: No approvers found in section '# PRODUCTION DEPLOYMENT APPROVER(S)' in ${approvers_path}" >&2
  exit 1
fi

echo "Resolved PRD deployment approvers from ${approvers_path}:"
echo "${prd_approvers}"

escape_for_vso() {
  local value="$1"
  value="${value//'%'/'%25'}"
  value="${value//$'\n'/'%0A'}"
  value="${value//$'\r'/'%0D'}"
  printf '%s' "${value}"
}

escaped="$(escape_for_vso "${prd_approvers}")"
echo "##vso[task.setvariable variable=PRD_APPROVERS;isOutput=true]${escaped}"