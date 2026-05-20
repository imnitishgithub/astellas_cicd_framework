#!/bin/bash
set -e
export PATH=/usr/local/bin:$PATH
WORKING_DIR=$1

echo "Running Terragrunt Init"
echo "=== DEBUG ENV ==="
echo "PATH=$PATH"

echo "=== VERIFY TERRAFORM ==="
which terraform || true
ls -l /usr/local/bin/terraform || true
terraform version
which terragrunt || true
terragrunt --version

echo "=== CLEARING TERRAGRUNT CACHE ==="
find $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME \
  -type d -name ".terragrunt-cache" -exec rm -rf {} + 2>/dev/null || true
echo "Cache cleared"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run-all init --terragrunt-source-update -- -upgrade -input=false

echo "Terragrunt Init completed"