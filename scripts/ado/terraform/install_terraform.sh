#!/bin/bash
set -e

TF_VERSION=$1

echo "Installing Terraform ${TF_VERSION}"

if command -v terraform >/dev/null 2>&1; then
    echo "Terraform already installed"
    terraform version
    exit 0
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