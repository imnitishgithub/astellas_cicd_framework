#!/bin/bash
set -e

TF_VERSION=$1

echo "Installing Terraform ${TF_VERSION}"

sudo rm -f /usr/local/bin/terraform

sudo apt-get update -y
sudo apt-get install -y unzip wget

wget -q \
https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_amd64.zip

unzip -o terraform_${TF_VERSION}_linux_amd64.zip

chmod +x terraform

sudo mv terraform /usr/local/bin/

which terraform
terraform version