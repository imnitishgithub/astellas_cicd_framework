#!/bin/bash

echo "=================================="
echo "Terraform Authentication Debug"
echo "=================================="

echo "ARM_CLIENT_ID: $ARM_CLIENT_ID"
echo "ARM_TENANT_ID: $ARM_TENANT_ID"
echo "ARM_SUBSCRIPTION_ID: $ARM_SUBSCRIPTION_ID"

export ARM_CLIENT_ID=${ARM_CLIENT_ID}
export ARM_CLIENT_SECRET=${ARM_CLIENT_SECRET}
export ARM_TENANT_ID=${ARM_TENANT_ID}
export ARM_SUBSCRIPTION_ID=${ARM_SUBSCRIPTION_ID}

export PATH=/usr/local/bin:$PATH

hash -r

export TG_NON_INTERACTIVE=true

echo "PATH=$PATH"

which terraform
terraform version

which terragrunt
terragrunt --version