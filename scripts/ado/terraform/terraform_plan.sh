#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Plan"

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

terragrunt run-all plan -out=tfplan