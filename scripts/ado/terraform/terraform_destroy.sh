#!/bin/bash
set -e

WORKING_DIR=$1

echo "Running Terragrunt Destroy"

#export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run --all init -- -upgrade

terragrunt run --all destroy \
  --in-dir $PIPELINE_WORKSPACE/tfplan

echo "Terraform Destroy completed successfully"