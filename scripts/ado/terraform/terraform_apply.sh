#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Apply"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

terragrunt run-all apply -auto-approve