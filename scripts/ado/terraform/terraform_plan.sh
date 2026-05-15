#!/bin/bash
set -e

WORKING_DIR=$1

echo "Running Terragrunt Plan"

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

# Create artifact directory

mkdir -p $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan

# Init
terragrunt run-all init -upgrade

# Plan
terragrunt run-all plan \
 -out=$BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan/tfplan

echo "Terraform Plan completed successfully"