#!/bin/bash
set -e

# Ensure terraform/terragrunt binaries are on PATH
export PATH=/usr/local/bin:$PATH

WORKING_DIR=$1
DESTROY=${2:-false}

echo "Running Terragrunt Plan"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/${WORKING_DIR}

source $BUILD_SOURCESDIRECTORY/astellas_cicd_framework/scripts/ado/terraform/auth.sh

mkdir -p $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan

terragrunt run --all init -- -upgrade

if [ "${DESTROY,,}" = "true" ]; then
    echo "Running Destroy Plan"

    terragrunt run --all plan \
      --out-dir $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan \
      -- -destroy
else
    echo "Running Normal Plan"

    terragrunt run --all plan \
      --out-dir $BUILD_ARTIFACTSTAGINGDIRECTORY/tfplan
fi

echo "Terraform Plan completed successfully"