#!/bin/bash
set -e

echo "Installing Terragrunt..."

TG_VERSION=${1:-1.0.4}

wget -q https://github.com/gruntwork-io/terragrunt/releases/download/v${TG_VERSION}/terragrunt_linux_amd64

chmod +x terragrunt_linux_amd64

sudo mv terragrunt_linux_amd64 /usr/local/bin/terragrunt

terragrunt --version