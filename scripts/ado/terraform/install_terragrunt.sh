#!/bin/bash
set -e

TG_VERSION=${1:-1.0.4}

sudo rm -f /usr/local/bin/terragrunt

wget -q \
https://github.com/gruntwork-io/terragrunt/releases/download/v${TG_VERSION}/terragrunt_linux_amd64

chmod +x terragrunt_linux_amd64

sudo mv terragrunt_linux_amd64 /usr/local/bin/terragrunt

which terragrunt
terragrunt --version