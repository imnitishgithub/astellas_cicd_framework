#!/bin/bash
set -e

WORKING_DIR=$1

echo "Running Terragrunt Apply"

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run-all init -upgrade

terragrunt run-all apply -auto-approve \
  $PIPELINE_WORKSPACE/tfplan/tfplan

echo "Terraform Apply completed successfully"