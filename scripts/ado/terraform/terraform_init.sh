#!/bin/bash

set -e

WORKING_DIR=$1

cd $(Pipeline.Workspace)/s/$(Build.Repository.Name)/${WORKING_DIR}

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