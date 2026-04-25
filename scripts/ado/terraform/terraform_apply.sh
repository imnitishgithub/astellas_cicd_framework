#!/bin/bash
set -e

WORKDIR=$1

echo "Running Terraform Apply"
cd $WORKDIR

terraform apply -auto-approve tfplan