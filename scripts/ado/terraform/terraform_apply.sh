#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Apply"

cd $BUILD_SOURCESDIRECTORY/$BUILD_REPOSITORY_NAME/$WORKDIR

terragrunt run-all apply -auto-approve