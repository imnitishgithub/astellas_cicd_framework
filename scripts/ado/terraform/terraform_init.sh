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

terragrunt run-all init