#!/bin/bash
set -e

# Ensure terraform/terragrunt binaries are on PATH
export PATH=/usr/local/bin:$PATH

WORKING_DIR=$1

echo "Running Terragrunt Destroy"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run --all init -- -upgrade

terragrunt run --all apply \
  --out-dir $PIPELINE_WORKSPACE/tfplan

echo "Terraform Destroy completed successfully"