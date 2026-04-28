#!/bin/bash
set -e

WORKDIR=$1

echo "Initializing Terragrunt in $WORKDIR"

cd $(Build.SourcesDirectory)/$WORKDIR

terragrunt run-all init
