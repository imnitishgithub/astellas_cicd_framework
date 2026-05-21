#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  run_bundle_command.sh validate <target> [bundle_dir]
  run_bundle_command.sh plan <target> [bundle_dir]
  run_bundle_command.sh summary <target> [bundle_dir]
  run_bundle_command.sh deploy <target> [bundle_dir]
  run_bundle_command.sh run <target> <bundle_dir> <bundle_job_name> [extra bundle run args...]
EOF
}

if [[ $# -lt 2 ]]; then
  usage
  exit 1
fi

command_name="${1}"
target="${2}"
bundle_dir="."
job_name=""
extra_args=()

if [[ "${command_name}" == "run" ]]; then
  if [[ $# -lt 4 ]]; then
    echo "ERROR: 'run' requires <target> <bundle_dir> <bundle_job_name>." >&2
    usage
    exit 1
  fi

  bundle_dir="${3}"
  job_name="${4}"
  if [[ $# -ge 5 ]]; then
    extra_args=("${@:5}")
  fi
else
  bundle_dir="${3:-.}"
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

for required_var in DATABRICKS_AUTH_TYPE DATABRICKS_CLIENT_ID SYSTEM_ACCESSTOKEN SYSTEM_OIDCREQUESTURI; do
  if [[ -z "${!required_var:-}" ]]; then
    echo "ERROR: ${required_var} is not set." >&2
    exit 1
  fi
done

if [[ "${DATABRICKS_AUTH_TYPE}" != "env-oidc" ]]; then
  echo "ERROR: DATABRICKS_AUTH_TYPE must be 'env-oidc'." >&2
  exit 1
fi

if [[ ! -d "${bundle_dir}" ]]; then
  echo "ERROR: bundle_dir does not exist: ${bundle_dir}" >&2
  exit 1
fi

refresh_databricks_oidc_token() {
  export DATABRICKS_OIDC_TOKEN
  DATABRICKS_OIDC_TOKEN="$(bash "${script_dir}/get_databricks_oidc_token.sh")"
}

run_databricks() {
  refresh_databricks_oidc_token
  databricks "$@"
}

cd "${bundle_dir}"

bundle_var_args=(--var="service_principal_name=${DATABRICKS_CLIENT_ID}")

case "${command_name}" in
  validate)
    run_databricks bundle validate -t "${target}" "${bundle_var_args[@]}" -o json > "bundle_validate_${target}.json"
    ;;

  plan)
    run_databricks bundle plan -t "${target}" "${bundle_var_args[@]}"
    ;;

  summary)
    run_databricks bundle summary -t "${target}" "${bundle_var_args[@]}"
    ;;

  deploy)
    deploy_args=(-t "${target}")
    deploy_args+=("${bundle_var_args[@]}")
    if [[ "${BUNDLE_FORCE_LOCK:-true}" == "true" ]]; then
      deploy_args+=(--force-lock)
    fi
    auto_approve_raw="${BUNDLE_AUTO_APPROVE:-false}"
    if [[ "${auto_approve_raw,,}" == "true" ]]; then
      deploy_args+=(--auto-approve)
    fi
    run_databricks bundle deploy "${deploy_args[@]}"
    ;;

  run)
    run_databricks bundle run -t "${target}" "${bundle_var_args[@]}" "${job_name}" "${extra_args[@]}"
    ;;

  *)
    echo "ERROR: Unsupported command '${command_name}'." >&2
    usage
    exit 1
    ;;
esac
