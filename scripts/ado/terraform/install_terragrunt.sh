#!/bin/bash
set -e

TG_VERSION=${1:-1.0.4}

echo "Installing Terragrunt v$TG_VERSION..."

INSTALL_DIR="$PIPELINE_WORKSPACE/terraform-bin"
mkdir -p $INSTALL_DIR

if [ -f "$INSTALL_DIR/terragrunt" ]; then
  echo "Terragrunt already exists"
else
  wget https://github.com/gruntwork-io/terragrunt/releases/download/v${TG_VERSION}/terragrunt_linux_amd64

  chmod +x terragrunt_linux_amd64
  mv terragrunt_linux_amd64 $INSTALL_DIR/terragrunt
fi

echo "Terragrunt version:"
$INSTALL_DIR/terragrunt --version