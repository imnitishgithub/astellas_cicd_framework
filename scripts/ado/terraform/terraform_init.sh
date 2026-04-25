#!/bin/bash
set -e

WORKDIR=$1

echo "Initializing Terragrunt in $WORKDIR"
cd $WORKDIR

terragrunt run-all init