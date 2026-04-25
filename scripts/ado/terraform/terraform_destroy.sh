#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Destroy"
cd $WORKDIR

terragrunt run-all destroy -auto-approve