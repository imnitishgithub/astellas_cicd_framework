#!/bin/bash
set -e

# Ensure terraform/terragrunt binaries are on PATH
export PATH=/usr/local/bin:$PATH

WORKING_DIR=$1

echo "Running Terragrunt Init"

echo "=== DEBUG ENV ==="
echo "PATH=$PATH"

echo "=== VERIFY TERRAFORM ==="

which terraform || true
ls -l /usr/local/bin/terraform || true
terraform version

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run --all init -- -upgrade

echo "Terragrunt Init completed"