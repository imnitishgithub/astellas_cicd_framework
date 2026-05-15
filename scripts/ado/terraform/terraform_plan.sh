#!/bin/bash
set -e

WORKING_DIR=$1
DESTROY=${2:-false}

echo "Running Terragrunt Plan"

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

# Create artifact directory
mkdir -p $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan

# Init
terragrunt run --all init -upgrade

# Destroy Plan
if [ "$DESTROY" = "true" ]; then

  echo "Running Destroy Plan"

  terragrunt run --all plan -destroy \
    --out-dir $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan

else

  echo "Running Normal Plan"

  terragrunt run --all plan \
    --out-dir $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan

fi

echo "Terraform Plan completed successfully"