#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  parse_bundle_plan.sh <plan_output_file>

Reads a 'databricks bundle plan' text output file, detects destructive actions
(delete or recreate of bundle resources), and emits ADO logging commands
that set job output variables 'destructive' (true|false) and 'planSummary'.
EOF
}

if [[ $# -ne 1 ]]; then
  usage >&2
  exit 1
fi

plan_file="$1"

if [[ ! -f "$plan_file" ]]; then
  echo "ERROR: plan file not found: ${plan_file}" >&2
  exit 1
fi

# Bundle plan text lines look like "<verb> <type>.<name>" with a bare lowercase
# verb (no -/+/~ sigil, no "resources." prefix).
destructive_regex='^(delete|recreate)[[:space:]]+[a-z_]+\.'

destructive_lines="$(grep -E "${destructive_regex}" "${plan_file}" || true)"

if [[ -z "${destructive_lines}" ]]; then
  echo "##vso[task.setvariable variable=destructive;isOutput=true]false"
  echo "##vso[task.setvariable variable=planSummary;isOutput=true]"
  exit 0
fi

max_lines=20
line_count=$(printf '%s\n' "${destructive_lines}" | wc -l | tr -d '[:space:]')

if [[ "${line_count}" -le "${max_lines}" ]]; then
  summary="${destructive_lines}"
else
  truncated="$(printf '%s\n' "${destructive_lines}" | head -n "${max_lines}")"
  remaining=$(( line_count - max_lines ))
  summary="${truncated}"$'\n'"... (${remaining} more, see Plan job log)"
fi

# ADO setvariable values cannot contain raw newlines; encode them.
summary_encoded="${summary//$'\n'/%0A}"

echo "##vso[task.setvariable variable=destructive;isOutput=true]true"
echo "##vso[task.setvariable variable=planSummary;isOutput=true]${summary_encoded}"
