#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Destroy"

cd $BUILD_SOURCESDIRECTORY/$WORKDIR

terragrunt run-all destroy -auto-approve