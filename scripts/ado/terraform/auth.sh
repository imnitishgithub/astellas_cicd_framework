#!/bin/bash
set -e

echo "=================================="
echo "Terraform Authentication Debug"
echo "=================================="

export PATH=/usr/local/bin:$PATH
export TG_NON_INTERACTIVE=true

# Validate variables are injected
if [ -z "$ARM_CLIENT_ID" ]; then
  echo "ERROR: ARM_CLIENT_ID missing"
  exit 1
fi

if [ -z "$ARM_CLIENT_SECRET" ]; then
  echo "ERROR: ARM_CLIENT_SECRET missing"
  exit 1
fi

if [ -z "$ARM_TENANT_ID" ]; then
  echo "ERROR: ARM_TENANT_ID missing"
  exit 1
fi

if [ -z "$ARM_SUBSCRIPTION_ID" ]; then
  echo "ERROR: ARM_SUBSCRIPTION_ID missing"
  exit 1
fi

# Export Azure auth variables
export ARM_CLIENT_ID
export ARM_CLIENT_SECRET
export ARM_TENANT_ID
export ARM_SUBSCRIPTION_ID

hash -r

echo "Authentication variables loaded"

echo "ARM_CLIENT_ID=${ARM_CLIENT_ID:0:6}*****"
echo "ARM_TENANT_ID=${ARM_TENANT_ID}"
echo "ARM_SUBSCRIPTION_ID=${ARM_SUBSCRIPTION_ID}"

echo "PATH=$PATH"

terraform version
terragrunt --version