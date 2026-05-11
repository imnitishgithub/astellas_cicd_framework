#!/bin/bash

set -e

WORKING_DIR=$1

cd $(Pipeline.Workspace)/s/$(Build.Repository.Name)/${WORKING_DIR}

source $(Pipeline.Workspace)/s/astellas_cicd_framework/scripts/ado/terraform/auth.sh

terragrunt run-all init -upgrade