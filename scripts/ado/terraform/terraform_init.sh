#!/bin/bash
set -e

WORKDIR=$1

echo "Initializing Terragrunt in $WORKDIR"
echo "Repo root: $BUILD_SOURCESDIRECTORY"

cd $BUILD_SOURCESDIRECTORY/$WORKDIR

terragrunt run-all init