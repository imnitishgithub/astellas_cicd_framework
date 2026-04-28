#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Destroy"

cd $(Build.SourcesDirectory)/$WORKDIR

terragrunt run-all destroy -auto-approve