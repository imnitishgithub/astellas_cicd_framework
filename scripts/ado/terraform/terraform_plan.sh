#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terragrunt Plan in $WORKDIR"
cd $WORKDIR

terragrunt run-all plan -out=tfplan