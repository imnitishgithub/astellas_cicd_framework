#!/usr/bin/env bash
set -euo pipefail

DATABRICKS_CLI_VERSION="0.297.2"

# If Databricks CLI was installed previously to $HOME/bin, ensure it's discoverable.
# (Some environments don't include $HOME/bin in PATH by default.)
if [ -d "${HOME}/bin" ]; then
  echo "##vso[task.prependpath]${HOME}/bin"
  export PATH="${HOME}/bin:${PATH}"
fi

install_with_apt() {
  if command -v sudo >/dev/null 2>&1; then
    # Prevent apt errors if a previous job was interrupted mid-install.
    sudo dpkg --configure -a || true
    sudo apt-get update
    sudo apt-get install -y "$@"
  else
    apt-get update
    apt-get install -y "$@"
  fi
}

if ! command -v curl >/dev/null 2>&1; then
  install_with_apt curl
fi

if ! command -v jq >/dev/null 2>&1; then
  install_with_apt jq
fi

if ! command -v unzip >/dev/null 2>&1; then
  install_with_apt unzip
fi

if ! command -v databricks >/dev/null 2>&1; then
  # Prefer a system-wide install when sudo is available (matches the pattern used in
  # federated_governance/data_contracts deploy scripts). Fallback to a user-writable
  # install when sudo isn't available.
  if command -v sudo >/dev/null 2>&1; then
    curl -fsSL "https://raw.githubusercontent.com/databricks/setup-cli/v${DATABRICKS_CLI_VERSION}/install.sh" | sudo sh
  else
    # The upstream install script switches to $HOME/bin when DATABRICKS_RUNTIME_VERSION is set.
    export DATABRICKS_RUNTIME_VERSION="${DATABRICKS_RUNTIME_VERSION:-0}"
    curl -fsSL "https://raw.githubusercontent.com/databricks/setup-cli/v${DATABRICKS_CLI_VERSION}/install.sh" | sh

    if [ -d "${HOME}/bin" ]; then
      echo "##vso[task.prependpath]${HOME}/bin"
      export PATH="${HOME}/bin:${PATH}"
    fi
  fi
fi

databricks -v
