#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Plan"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

terragrunt run-all plan -out=tfplan