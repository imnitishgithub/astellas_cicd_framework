#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Plan"
echo "Repo root: $BUILD_SOURCESDIRECTORY"

cd $BUILD_SOURCESDIRECTORY/$WORKDIR

terragrunt run-all plan -out=tfplan