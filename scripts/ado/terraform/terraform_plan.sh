#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Plan"

cd $(Build.SourcesDirectory)/$WORKDIR

terragrunt run-all plan -out=tfplan