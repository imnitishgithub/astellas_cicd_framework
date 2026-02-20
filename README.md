# Astellas CI/CD Framework

Centralized Azure DevOps templates and helper scripts for Databricks Asset Bundles (DAB) repositories.

## Current Stable Reference

- Current stable tag: `v0.1.1`
- Production deploy stage (`DeployPrd`) is tag-gated and runs only for refs matching `refs/tags/v*`.
- Non-production deploy stages (`DeployDev`, `DeployVal`) run from `refs/heads/main` or via manual trigger on any branch.
- Recommended consumer reference: `ref: refs/tags/v0.1.1`

## Repository Structure

```text
.
|-- templates/
|   |-- pipelines/
|   |   `-- databricks-dab.yml
|   `-- steps/
|       `-- databricks-bundle-deploy.yml
|-- scripts/
|   `-- ado/
|       |-- install_databricks_cli.sh
|       |-- get_databricks_oidc_token.sh
|       |-- run_bundle_command.sh
|       |-- seed_python_toolcache.sh
|       `-- resolve_prd_approvers.sh
`-- examples/
    `-- consumer/
        `-- azure-pipelines.yml
```

## Pipeline Behavior

Template entrypoint: `templates/pipelines/databricks-dab.yml`

- `Validate` stage runs only for PR builds (`Build.Reason == PullRequest`).
- `BuildArtifact` runs for non-PR builds on `main`, `v*` tags, or manual triggers and publishes immutable source as `bundle_source`.
- `DeployDev` runs only when:
  - source ref is `refs/heads/main`, or trigger is manual from any branch
  - `environment == dev`
- `DeployVal` runs only when:
  - source ref is `refs/heads/main`
  - `environment == val`
- `DeployPrd` runs only when:
  - source ref starts with `refs/tags/v`
  - manual approval is completed

Queue-time template parameters:

- `environment`: `dev | val | prd`
- `workspace`: `EU | US`
- `bundleRunJobNames`: optional list of post-deploy bundle jobs (default: [] = deploy-only)

## Authentication Model

The framework uses Databricks `env-oidc` authentication with Azure DevOps runtime OIDC token exchange.

Required environment variables:

- `DATABRICKS_AUTH_TYPE=env-oidc`
- `DATABRICKS_HOST`
- `DATABRICKS_CLIENT_ID`
- `SYSTEM_ACCESSTOKEN`
- `SYSTEM_OIDCREQUESTURI`

`run_bundle_command.sh` refreshes `DATABRICKS_OIDC_TOKEN` before each Databricks CLI invocation and supports `validate`, `summary`, `deploy`, and `run` commands.

During deploy stages the pipeline runs `validate → summary → deploy` in sequence, printing a human-readable bundle diff before applying changes.

`seed_python_toolcache.sh` is a self-hosted agent workaround that seeds the Azure Pipelines toolcache with a known Python version when `UsePythonVersion` fails due to missing `libpython`. Both the PR validation and deploy stages install dependencies into an isolated `.venv`.

## Required Azure DevOps Setup

- Agent pool variable: `POOL_NAME`
- Enable script access to OAuth token (`System.AccessToken`) in pipeline settings.
- Configure Databricks workload identity federation trust for Azure DevOps issuer.
- Provide environment variable groups by region:
  - EU: `DBX_FND_EU_DEV`, `DBX_FND_EU_VAL`, `DBX_FND_EU_PRD`
  - US: `DBX_FND_US_DEV`, `DBX_FND_US_VAL`, `DBX_FND_US_PRD`
- Minimum Databricks variables per group:
  - `DATABRICKS_HOST`
  - `DATABRICKS_CLIENT_ID`

## Production Approvals (`APPROVERS`)

Production approvers are resolved from the consumer repository `APPROVERS` file by `scripts/ado/resolve_prd_approvers.sh`.

Required section header:

- `# PRODUCTION DEPLOYMENT APPROVER(S)`

Parser behavior:

- Reads only entries under that section.
- Ignores blank lines and comment lines.
- De-duplicates repeated entries.
- Fails when no approvers are found in the section.

## Consumer Usage

Consumer repositories should reference this repo as a resource and extend `templates/pipelines/databricks-dab.yml`.

Example: `examples/consumer/azure-pipelines.yml`

