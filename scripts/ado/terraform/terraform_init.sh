#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terraform Init in $WORKDIR"
cd $WORKDIR

terraform init