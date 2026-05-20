# Astellas CI/CD Framework

Centralized Azure DevOps pipeline templates and helper scripts for Databricks repository workflows, including both bundle and Python-wheel release pipelines.

## Release and versioning

- **Current stable release:** `v0.8.0`
- Framework changes should be consumed by pinning a release tag (example below).
- Production deployments (DAB) are tag-driven by `release/*` refs (calver, e.g. `release/20260301.1`).

## Repository layout

```text
.
|-- templates/
|   |-- pipelines/
|   |   |-- databricks-dab.yml     # Databricks Asset Bundle deployment pipeline
|   |   `-- python-wheel.yml       # Python wheel build/deploy pipeline
|   `-- steps/
        |-- bundle-validate-step.yml     # Validate the bundle
|       |-- databricks-bundle-deploy.yml # Shared bundle deploy + post-deploy jobs
|       |-- install-dabs-helper.yml      # Pip-install astellas_cicd_dabs before bundle commands
|       `-- python-wheel-deploy.yml      # Upload wheel to Databricks Volume
|-- scripts/
|   |-- ado/
|   |   |-- build_wheel.sh              # Build wheel package
|   |   |-- get_databricks_oidc_token.sh
|   |   |-- install_databricks_cli.sh   # Install Databricks CLI on agent
|   |   |-- resolve_prd_approvers.sh    # Read APPROVERS section in consumer repo
|   |   |-- run_bundle_command.sh       # Wrapper for validate/summary/deploy/run
|   |   |-- setup_python.sh             # Setup Python (toolcache + optional venv)
|   |   |-- validate_approvers.sh       # Check the APPROVERS files and its conditions
|   |   |-- upload_wheel.sh             # Upload wheel artifact to Databricks volume
|   |   |-- validate_bundle_permissions.py # Validate CAN_MANAGE permission
|   |   |-- validate_framework_pin.sh   # Check the Framework pins branch / release tag
|   |   |-- validate_release_tag.sh     # Validate calver release tag format + ordering
|   |   `-- validate_wheel_versions.sh  # Validate that wheel versions exist in Databricks
|   `-- dabs_helpers/                   # astellas_cicd_dabs Python package
|       |-- pyproject.toml
|       `-- astellas_cicd_dabs/         # Shared DAB loader modules consumed by bundle repos
|--templates
|   |-- pipelines
|   |   |-- databricks-dab.yml
|   |   `-- python-wheel.yml
|   |-- steps
|   |   |-- databricks-bundle-deploy.yml
|   |   |-- install-dabs-helper.yml
|   |   |-- pr-validate-step.yml
|   |   `-- python-wheel-deploy.yml
|-- tests/
|   |-- run_all.sh                     # Test runner
|   |-- helpers.sh                     # Shared test utilities
|   `-- test_*.sh                      # Per-script test suites
|-- azure-pipelines.yml                # PR validation (runs tests)
|-- CHANGELOG.md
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
      ref: refs/tags/v0.8.0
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
      ref: refs/tags/v0.8.0

extends:
  template: templates/pipelines/databricks-dab.yml@cicdFramework
  parameters:
    workspace: EU            # any value; resolves to <variableGroupPrefix>_<workspace>_<env> group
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
      ref: refs/tags/v0.8.0

extends:
  template: templates/pipelines/python-wheel.yml@cicdFramework
  parameters:
    environment: dev        # dev | val | prd
    workspace: ALL          # EU | US | ALL
    runTests: true
    volumePath: library_management/python_wheels
```

## Template behavior

### `templates/pipelines/databricks-dab.yml`

**Parameters**

- `workspace` (string) default `EU` - any value; the matching `<variableGroupPrefix>_<workspace>_<env>` variable group must exist in ADO
- `environment` (`dev` | `val` | `prd`) default `dev`
- `bundleRunJobNames` (list) default `[]`
- `databricksClientId` (string) default `''` - per-project Databricks SP application ID; overrides `DATABRICKS_CLIENT_ID` from the variable group when set
- `variableGroupPrefix` (string) default `'DBX_FND'` - lets consumers define the variable group prefix.
- `pythonVersion` (string) default `'3.12'` - pins the Python version (`3.11` or `3.12`) used by the pipeline agent.
- `preDeploySteps` (stepList) default `[]` - custom steps to run in each `Deploy*` stage before the bundle deploy. Typical use: env-specific source file substitution, pre-flight checks.

  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      preDeploySteps:
        - task: Bash@3
          displayName: 'Resolve dashboard variables'
          inputs:
            targetType: inline
            script: |
              cd $(Pipeline.Workspace)/bundle_source
              bash scripts/replace_dashboard_vars.sh ${{ parameters.environment }}
  ```

- `postDeploySteps` (stepList) default `[]` - custom steps to run in each `Deploy*` stage after the bundle deploy. Typical use: notifications, smoke tests, tagging.

  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      postDeploySteps:
        - bash: |
            echo "deploy complete for ${{ parameters.environment }}"
          displayName: Post-deploy notify
  ```

**Stage flow**

1. `Validate` runs on PRs only: three parallel jobs (`ValidateDev`, `ValidateVal`, `ValidatePrd`).
2. `PublishSource` runs on non-PR source:
   - `main`
   - tags matching `release/*`
   - manual runs in `dev`
3. `DeployDev` runs when environment is `dev` and the branch is `main` or any branch in manual mode.
4. `DeployVal` runs on `main` only when environment is `val`.
5. `DeployPrd` runs for `release/*` tags only:
   - Validates calver format (`YYYYMMDD.N`) and ordering (must be newer than latest tag)
   - Resolves approvers from consumer `APPROVERS` file
   - Requires manual approval before deploying

**Framework pin checks**

PRs fail validation if:
- Framework pins to a branch instead of a release tag

**APPROVERS checks**

PRs fail validation if:
- APPROVERS file is missing
- APPROVERS is missing a required section header
- APPROVERS has an invalid or unknown user
- REQUIRED or PRODUCTION section is empty

**Permission guard (val/prd)**
 
PRs fail validation if `bundle/targets.yml` grants `CAN_MANAGE` to any user or group on val or prd. Service principals are allowed.

### `templates/pipelines/python-wheel.yml`

**Parameters**

- `environment` (`dev` | `val` | `prd`) default `dev`
- `workspace` (`EU` | `US` | `ALL`) default `ALL`
- `volumePath` (string) default `library_management/python_wheels` — env prefix (`platform_assets_{env}`) is prepended by the template
- `runTests` (boolean) default `true`

**Stage flow**

1. `Validate` builds wheel and optionally runs tests on PRs.
2. `PublishArtifact` builds and publishes `wheel_artifact` on non-PR `main` or manual runs.
3. `DeployDev` uploads to `platform_assets_dev` when `environment == 'dev'`.
4. `DeployVal` uploads to `platform_assets_val` when `environment == 'val'` and source is `main` or manual.
5. `DeployPrd` uploads to `platform_assets_prd` when `environment == 'prd'` and source is `main`; requires manual approval via `APPROVERS` file.
6. `TagRelease` checks `pyproject.toml` and creates `v<version>` tag; skipped for pre-release versions (`beta`, `dev`).

## Environment variables / permissions required

### Authentication

The templates use OIDC-based Databricks auth (`DATABRICKS_AUTH_TYPE=env-oidc`), with workspace client credentials provided through Azure DevOps variable groups.

| Region | Variable groups | Used by |
|---|---|---|
| EU | `DBX_FND_EU_DEV`, `DBX_FND_EU_VAL`, `DBX_FND_EU_PRD` | DAB, Python wheel deploy |
| US | `DBX_FND_US_DEV`, `DBX_FND_US_VAL`, `DBX_FND_US_PRD` | DAB, Python wheel deploy |



## Production deployment contract

### Release tags

DAB production deployments are gated by calver release tags:

- Single-project: `release/YYYYMMDD.N` (e.g. `release/20260316.1`)

`validate_release_tag.sh` enforces:
- Valid date (real month/day) and sequence >= 1
- Tag must be newer than the latest existing tag in the same namespace

### Approvers

The approver list is read from consumer repository `APPROVERS` by `scripts/ado/resolve_prd_approvers.sh`.

Required section header:

```text
# PRODUCTION DEPLOYMENT APPROVER(S)
```
