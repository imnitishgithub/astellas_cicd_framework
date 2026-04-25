#!/bin/bash
set -e

WORKDIR=$1
TFVARS=$2

echo "Running Terraform Plan"
cd $WORKDIR

terraform plan -var-file=$TFVARS -out=tfplan