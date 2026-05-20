#!/bin/bash
set -e

WORKING_DIR=$1

echo "Running Terragrunt Init"

export PATH=/usr/local/bin:$PATH

hash -r

echo "PATH=$PATH"

which terraform
terraform version

which terragrunt
terragrunt --version

cd "$BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}"

source \
"$BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh"

terragrunt run --all init -- -upgrade

echo "Terragrunt Init completed"