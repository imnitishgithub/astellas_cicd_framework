#!/bin/bash
set -e

WORKDIR=$1

echo "Repo root: $BUILD_SOURCESDIRECTORY"
echo "Repo name: $BUILD_REPOSITORY_NAME"
echo "Initializing Terragrunt in $WORKDIR"

export PATH=$PIPELINE_WORKSPACE/terraform-bin:$PATH

echo "PATH: $PATH"
which terragrunt || true

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

#find . -type d -name ".terragrunt-cache" -exec rm -rf {} +
#find . -type d -name ".terraform" -exec rm -rf {} +
#find . -name ".terraform.lock.hcl" -delete

terragrunt run-all init -upgrade