# Astellas CI/CD Framework

Centralized Azure DevOps pipeline templates and helper scripts for Databricks Asset Bundle (DAB) repositories.

**Current stable release:** `v0.2.0`  
**Current main state:** includes Python wheel templates (`templates/pipelines/python-wheel.yml`, `templates/steps/python-wheel-deploy.yml`, `scripts/ado/build_wheel.sh`, `scripts/ado/upload_wheel.sh`)

---

## Quick Start

For DAB consumers, reference this repo as a resource and extend the DAB template:

```yaml
resources:
  repositories:
    - repository: cicdFramework
      type: git
      name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
      ref: refs/tags/v0.2.0  # always pin to a release tag, never main

extends:
  template: templates/pipelines/databricks-dab.yml@cicdFramework
  parameters:
    workspace: EU          # EU | US
    environment: dev       # dev | val | prd
    bundleRunJobNames:
      - my_post_deploy_job # optional: post-deploy jobs to run

---

For Python wheel consumers, temporarily reference `main` until `v0.2.0` is tagged:

```yaml
resources:
  repositories:
    - repository: cicdFramework
      type: git
      name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
      ref: refs/heads/main

extends:
  template: templates/pipelines/python-wheel.yml@cicdFramework
  parameters:
    workspace: EU          # EU | US
```
```

A fully working consumer example is available in [databricks_repo_template](https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/databricks_repo_template).

---

## Repository Structure

```text
.
|-- templates/
|   |-- pipelines/
|   |   `-- databricks-dab.yml          # Main pipeline entrypoint (extend this)
|   |   `-- python-wheel.yml           # Python wheel pipeline entrypoint
|   `-- steps/
|       `-- databricks-bundle-deploy.yml # Deploy step template
|       `-- python-wheel-deploy.yml      # Python wheel deploy step template
|-- scripts/
|   `-- ado/
|       |-- install_databricks_cli.sh   # Installs Databricks CLI on agent
|       |-- get_databricks_oidc_token.sh
|       |-- run_bundle_command.sh       # Wraps validate / summary / deploy / run
|       |-- seed_python_toolcache.sh    # Self-hosted agent Python workaround
|       |-- build_wheel.sh              # Build Python wheel for release pipelines
|       `-- upload_wheel.sh             # Upload Python wheel package to artifact feed
|       `-- resolve_prd_approvers.sh    # Parses APPROVERS for production gates
```

---

## Pipeline Stages

| Stage | When it runs |
|---|---|
| `Validate` | PR builds only |
| `BuildArtifact` | Non-PR builds from `main`, `v*` tags, or manual trigger |
| `DeployDev` | `main` or any branch (manual trigger only), `environment == dev` |
| `DeployVal` | `main` only, `environment == val` |
| `DeployPrd` | `v*` tags only, after manual approval gate |

Each deploy stage runs **validate → summary → deploy** in sequence before applying changes.

---

## Authentication

The framework authenticates to Databricks using `env-oidc` — no PAT tokens or stored secrets required.

At runtime, the pipeline agent (running on the **Astellas centralized Managed DevOps Pool**) exchanges its Azure DevOps OIDC token for a short-lived Databricks token using a **service principal** configured with a federated identity credential in Databricks. Each region and environment has a dedicated service principal, and its credentials are stored in an Azure DevOps variable group:

| Region | Variable groups |
|---|---|
| EU | `DBX_FND_EU_DEV`, `DBX_FND_EU_VAL`, `DBX_FND_EU_PRD` |
| US | `DBX_FND_US_DEV`, `DBX_FND_US_VAL`, `DBX_FND_US_PRD` |

Each variable group contains:

- `DATABRICKS_HOST` — the workspace URL (e.g. `https://adb-xxx.azuredatabricks.net`)
- `DATABRICKS_CLIENT_ID` — the service principal's application (client) ID

The service principal must have a corresponding **federated identity credential** configured in Databricks, with the Azure DevOps OIDC issuer and subject matching the pipeline's identity.

---

## Production Approvals

Production approvers are read from the consumer repository `APPROVERS` file by `resolve_prd_approvers.sh`. The file supports three sections — only `# PRODUCTION DEPLOYMENT APPROVER(S)` section gates deployments:

```
# APPROVERS FILE RULES
# - Add each approver on a separate line under the relevant section.
# - Use individual Astellas email addresses only (example: A123456@astellas.com).
# - Do not use groups, aliases, distribution lists, or @mentions.
# - Keep section headers exactly as-is; pipeline automation parses them.

# REQUIRED PULL REQUEST APPROVER(S)
A1234567@astellas.com

# OPTIONAL PULL REQUEST APPROVER(S)
# A1234567@astellas.com

# PRODUCTION DEPLOYMENT APPROVER(S)
A1234567@astellas.com
```
