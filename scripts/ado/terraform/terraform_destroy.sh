#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Destroy"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

source $(Pipeline.Workspace)/s/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run-all destroy -auto-approve