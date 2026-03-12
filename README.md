# Astellas CI/CD Framework

Centralized Azure DevOps pipeline templates and helper scripts for Databricks repository workflows, including both bundle and Python-wheel release pipelines.

## Release and versioning

- **Current stable release:** `v0.2.0`
- Framework changes should be consumed by pinning a release tag (example below), not by feature branches.
- Production deployments in the DAB flow are tag-driven by `v*` refs.

## Repository layout

```text
a[.]
|-- templates/
|   |-- pipelines/
|   |   |-- databricks-dab.yml     # Databricks Asset Bundle deployment pipeline
|   |   `-- python-wheel.yml       # Python wheel build/deploy pipeline
|   `-- steps/
|       |-- databricks-bundle-deploy.yml # Shared bundle deploy + post-deploy jobs
|       `-- python-wheel-deploy.yml      # Upload wheel to Databricks Volume
|-- scripts/
|   `-- ado/
|       |-- build_wheel.sh              # Build wheel package
|       |-- get_databricks_oidc_token.sh
|       |-- install_databricks_cli.sh   # Install Databricks CLI on agent
|       |-- resolve_prd_approvers.sh    # Read APPROVERS section in consumer repo
|       |-- run_bundle_command.sh       # Wrapper for validate/summary/deploy/run
|       |-- seed_python_toolcache.sh    # Ensure Python tool availability
|       `-- upload_wheel.sh             # Upload wheel artifact to Databricks volume
|-- README.md
```

## How to consume the framework

Use one repo resource entry and pin to a release tag:

```yaml
resources:
  repositories:
    - repository: cicdFramework
      type: git
      name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
      ref: refs/tags/v0.2.0
```

Then extend the required template under `extends`.

## Quick Start (two current templates)

### 1) Databricks Asset Bundle (`databricks-dab.yml`)

```yaml
resources:
  repositories:
    - repository: cicdFramework
      type: git
      name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
      ref: refs/tags/v0.2.0

extends:
  template: templates/pipelines/databricks-dab.yml@cicdFramework
  parameters:
    workspace: EU            # EU | US
    environment: dev         # dev | val | prd
    bundleRunJobNames:
      - my_post_deploy_job   # optional
```

### 2) Python wheel release (`python-wheel.yml`)

```yaml
resources:
  repositories:
    - repository: cicdFramework
      type: git
      name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
      ref: refs/tags/v0.2.0

extends:
  template: templates/pipelines/python-wheel.yml@cicdFramework
  parameters:
    workspace: ALL          # EU | US | ALL
    runTests: true
    volumePath: /Volumes/platform_assets/library_management/python_wheels
```

### 3) Adding a future template

Use the same pattern:

- Add a new entry under `templates/pipelines/`.
- Add supporting step templates under `templates/steps/` only if needed.
- Document the new template in this README with a short usage block.
- Cut a release tag before asking consumers to pin to it.

## Template behavior

### `templates/pipelines/databricks-dab.yml`

**Parameters**

- `workspace` (`EU` | `US`) default `EU`
- `environment` (`dev` | `val` | `prd`) default `dev`
- `bundleRunJobNames` (list) default `[]`

**Stage flow**

1. `Validate` runs on PRs only.
2. `BuildArtifact` runs on non-PR source:
   - `main`
   - tags matching `v*`
   - manual runs in `dev`
3. `DeployDev` runs when environment is `dev` and the branch is `main` or any branch in manual mode.
4. `DeployVal` runs on `main` only when environment is `val`.
5. `DeployPrd` runs for `v*` tags, with approvers loaded from consumer `APPROVERS` file.

### `templates/pipelines/python-wheel.yml`

**Parameters**

- `workspace` (`EU` | `US` | `ALL`) default `ALL`
- `volumePath` (string) default `/Volumes/platform_assets/library_management/python_wheels`
- `runTests` (boolean) default `true`

**Stage flow**

1. `Validate` builds wheel and optionally runs tests on PRs.
2. `BuildArtifact` builds and publishes `wheel_artifact` on non-PR `main` or manual runs.
3. `Deploy` uploads to Databricks volume per workspace (`EU`, `US`, or both).
4. `TagRelease` checks `pyproject.toml` and creates `v<version>` on `main` when available.

## Environment variables / permissions required

### Authentication

The templates use OIDC-based Databricks auth (`DATABRICKS_AUTH_TYPE=env-oidc`), with workspace client credentials provided through Azure DevOps variable groups.

| Region | Variable groups | Used by |
|---|---|---|
| EU | `DBX_FND_EU_DEV`, `DBX_FND_EU_VAL`, `DBX_FND_EU_PRD` | DAB, Python wheel deploy |
| US | `DBX_FND_US_DEV`, `DBX_FND_US_VAL`, `DBX_FND_US_PRD` | DAB, Python wheel deploy |

Each variable group must provide:

- `DATABRICKS_HOST`
- `DATABRICKS_CLIENT_ID`
- `SYSTEM_ACCESSTOKEN` (auto-provided by pipeline)

`dbx` auth also uses the OIDC request URI exposed by the hosted ADO agent.

### Pool and checkout requirements

- Define `POOL_NAME` where templates expect a named agent pool in deploy stages.
- Use `persistCredentials: true` where needed for tagging workflows.

## Production approval contract

For DAB production deployments, the approver list is read from consumer repository `APPROVERS` by
`scripts/ado/resolve_prd_approvers.sh` and must include a section exactly named:

```text
# PRODUCTION DEPLOYMENT APPROVER(S)
```

The parser in `resolve_prd_approvers.sh`:

- Reads only that section
- Ignores blank lines and comment lines
- Requires at least one valid entry
- De-duplicates entries

## Notes for current state

- `feature/python_wheel_template` has already been merged into `main` and tagged as `v0.2.0`.
- `main` now contains all current templates shown above.
- Use this repo as the source of truth for stable pipeline contracts.

For a full consumer example, see `databricks_repo_template`.
