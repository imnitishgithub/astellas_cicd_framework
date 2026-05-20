#!/bin/bash
set -e

echo "Installing Terragrunt..."

TG_VERSION=${1:-1.0.4}

# Check if correct version already installed
if command -v terragrunt >/dev/null 2>&1; then
    INSTALLED_TG=$(terragrunt --version 2>/dev/null | grep -oP '\d+\.\d+\.\d+' | head -1)
    if [ "$INSTALLED_TG" = "$TG_VERSION" ]; then
        echo "Terragrunt ${TG_VERSION} already installed"
        terragrunt --version
        exit 0
    else
        echo "Found Terragrunt $INSTALLED_TG, need $TG_VERSION. Reinstalling..."
    fi
fi

wget -q https://github.com/gruntwork-io/terragrunt/releases/download/v${TG_VERSION}/terragrunt_linux_amd64

chmod +x terragrunt_linux_amd64

sudo mv terragrunt_linux_amd64 /usr/local/bin/terragrunt

terragrunt --version