#!/bin/bash
set -e

WORKDIR=$1

echo "Initializing Terragrunt in $WORKDIR"
echo "Repo root: $BUILD_SOURCESDIRECTORY"
echo "Repo name: $BUILD_REPOSITORY_NAME"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

terragrunt run-all init