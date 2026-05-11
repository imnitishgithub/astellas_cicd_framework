#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Apply"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

echo "=================================="
echo "Terraform Authentication Debug"
echo "=================================="

echo "ARM_CLIENT_ID: $ARM_CLIENT_ID"
echo "ARM_TENANT_ID: $ARM_TENANT_ID"
echo "ARM_SUBSCRIPTION_ID: $ARM_SUBSCRIPTION_ID"

echo "=================================="

export ARM_CLIENT_ID=$ARM_CLIENT_ID
export ARM_CLIENT_SECRET=$ARM_CLIENT_SECRET
export ARM_TENANT_ID=$ARM_TENANT_ID
export ARM_SUBSCRIPTION_ID=$ARM_SUBSCRIPTION_ID

export TG_NON_INTERACTIVE=true


terragrunt run-all init -upgrade

terragrunt run-all apply -auto-approve \
  $PIPELINE_WORKSPACE/tfplan/tfplan

echo "Terraform Apply completed successfully"