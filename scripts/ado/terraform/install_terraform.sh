#!/bin/bash
set -e

TF_VERSION=$1

echo "Installing Terraform v$TF_VERSION..."

INSTALL_DIR="$PIPELINE_WORKSPACE/terraform-bin"
mkdir -p $INSTALL_DIR

if [ -f "$INSTALL_DIR/terraform" ]; then
  echo "Terraform already exists in cache"
else
  sudo apt-get update -y
  sudo apt-get install -y unzip

  wget https://releases.hashicorp.com/terraform/${TF_VERSION}/terraform_${TF_VERSION}_linux_amd64.zip

  unzip terraform_${TF_VERSION}_linux_amd64.zip

  sudo mv terraform /usr/local/bin/
  sudo chmod +x /usr/local/bin/terraform
fi

echo "Terraform version:"
$INSTALL_DIR/terraform version