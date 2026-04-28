#!/bin/bash
set -e

WORKDIR=$1

echo "PWD: $(pwd)"
echo "Listing root:"
ls -R $BUILD_SOURCESDIRECTORY

echo "Initializing Terragrunt in $WORKDIR"
echo "Repo root: $BUILD_SOURCESDIRECTORY"

cd $BUILD_SOURCESDIRECTORY/$WORKDIR

terragrunt run-all init