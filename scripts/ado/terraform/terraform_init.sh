#!/bin/bash
set -e

WORKING_DIR=$1

echo "Running Terragrunt Init"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

echo "=== VERIFY TERRAFORM ==="

which terraform

terraform version

echo "=== RUN TERRAFORM INIT ==="

terragrunt run --all init -- -upgrade

echo "Terragrunt Init completed"
