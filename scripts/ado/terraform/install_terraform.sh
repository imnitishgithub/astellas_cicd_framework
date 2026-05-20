#!/bin/bash
set -e

TF_VERSION=$1

echo "Installing Terraform ${TF_VERSION}"

# Check if correct version already installed
if command -v terraform >/dev/null 2>&1; then
    INSTALLED_VERSION=$(terraform version -json | grep -o '"terraform_version":"[^"]*"' | cut -d'"' -f4 2>/dev/null || terraform version | head -1 | grep -oP '\d+\.\d+\.\d+')
    if [ "$INSTALLED_VERSION" = "$TF_VERSION" ]; then
        echo "Terraform ${TF_VERSION} already installed"
        terraform version
        exit 0
    else
        echo "Found Terraform $INSTALLED_VERSION, need $TF_VERSION. Reinstalling..."
    fi
fi

sudo apt-get update -y
sudo apt-get install -y unzip wget

wget https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_amd64.zip

unzip -o terraform_${TF_VERSION}_linux_amd64.zip

sudo mv terraform /usr/local/bin/
sudo chmod +x /usr/local/bin/terraform

echo "Verifying installation"

which terraform
terraform version

echo "Terraform installation completed"