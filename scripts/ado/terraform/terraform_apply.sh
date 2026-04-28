#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Apply"

cd $(Build.SourcesDirectory)/$WORKDIR

terragrunt run-all apply -auto-approve