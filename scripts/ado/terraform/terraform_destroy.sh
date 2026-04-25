#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terraform Destroy"
cd $WORKDIR

terraform destroy -auto-approve