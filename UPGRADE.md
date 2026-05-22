<!--
Maintainer note: when adding a new release section, follow the conventions
already present in this file: explicit HTML anchor `<a id="vX.Y.Z"></a>`
immediately above the `## vX.Y.Z` heading, imperative voice, single
before/after code blocks tagged with the language. Append the new section
at the top. TOC links use the dotted form `[vX.Y.Z](#vX.Y.Z)`.
-->

# Upgrade Guide

This guide lists the changes a consumer repo must make to land on each release of `astellas_cicd_framework`. Each section assumes the consumer is on the immediately prior version. A consumer jumping multiple versions reads sections in order from their current version forward.

**Required actions** are changes the consumer must make for the pipeline to keep working. **Optional adoption** lists new features the consumer can opt into. Sections marked `_No consumer action required._` or `_No new optional features._` are intentional: the release was considered and nothing was needed.

For framework-internal change history, see [CHANGELOG.md](CHANGELOG.md).

## Table of Contents

- [v0.8.0](#v0.8.0)
- [v0.7.0](#v0.7.0)
- [v0.6.0](#v0.6.0)
- [v0.5.0](#v0.5.0)
- [v0.4.2](#v0.4.2)
- [v0.4.1](#v0.4.1)
- [v0.4.0](#v0.4.0)
- [v0.3.0](#v0.3.0)
- [v0.2.0](#v0.2.0)
- [v0.1.2](#v0.1.2)
- [v0.1.1](#v0.1.1)

<a id="v0.8.0"></a>
## v0.8.0

### Required actions

- **`azure-pipelines.yml`**: Bump the framework pin to `refs/tags/v0.8.0`. PRs now fail validation if the `cicdFramework` ref is a branch instead of a `refs/tags/v*` tag.
  ```yaml
  # Before
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.7.0
  # After
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.8.0
  ```

- **`APPROVERS`**: Make sure the file exists at the repo root and contains all three section headers exactly as below. PRs now fail validation if the file is missing, any header is missing or misspelled, the `REQUIRED` or `PRODUCTION` section is empty, or any listed entry does not resolve to a valid ADO identity. Keep entries as individual Astellas emails, one per line, no groups or aliases.
  ```bash
  # Before (loose: only PRODUCTION header was parsed, no identity checks)
  # PRODUCTION DEPLOYMENT APPROVER(S)
  first.last@astellas.com

  # After (all three headers required, all entries must resolve in ADO)
  # REQUIRED PULL REQUEST APPROVER(S)
  reviewer.one@astellas.com

  # OPTIONAL PULL REQUEST APPROVER(S)

  # PRODUCTION DEPLOYMENT APPROVER(S)
  approver.one@astellas.com
  ```

### Optional adoption

- **`table_update` trigger type**: Fire a job when listed Unity Catalog tables change. Set `trigger_type` to `table_update` on the row and pass table names through `file_arrival_trigger_options` as a JSON list, or as a dict with `table_names`, `condition`, `min_time_between_triggers_seconds`, `wait_after_last_change_seconds` overrides.

- **`domain_tag`, `subdomain_tag`, `region_tag` bundle variables**: Stamp `domain`, `subdomain`, `region` tags on every generated pipeline and job. Missing variables fall back to `missing_<name>_tag` placeholders.
  ```yaml
  # bundle/targets.yml (per target)
  variables:
    domain_tag: foundation
    subdomain_tag: ingestion
    region_tag: eu
  ```

- **`astellas_deployment_mode` bundle variable**: Isolate dev/branch deployments from the production metadata table. Any value other than `production_mode` suffixes the metadata table name with `_<target>`, so feature branches do not write to prod state.
  ```yaml
  # bundle/targets.yml
  variables:
    astellas_deployment_mode: development_mode
  ```

- **`output_generated_sql` bundle variable**: Set `transformation.output_sql_path` on transformation pipelines so generated SQL is written to the given path.
  ```yaml
  variables:
    output_generated_sql: /Volumes/<catalog>/<schema>/<volume>/generated_sql
  ```

- **`region` bundle variable**: Set to `us` to pick AMD node SKUs (`Standard_D*ads_v5`) for pipeline and job clusters. Any other value keeps the Intel SKUs (`Standard_D*ds_v5`).
  ```yaml
  variables:
    region: us
  ```

- **Per-row `cluster_key` on job clusters**: Job clusters now use each row's `cluster_key` (`small`, `medium`, `large`) instead of always `medium`. Set the column per row in the pipeline metadata TSV to right-size each job. Preset worker counts changed: `small` is now 3 (was 2) and `large` is now 8 (was 10); `medium` stays at 5.

- **Cluster log visibility**: Pipeline clusters now set `spark.databricks.acl.needAdminPermissionToViewLogs=false` so non-admin users can view logs. No action needed; this applies automatically on the next deploy.

<a id="v0.7.0"></a>
## v0.7.0

### Required actions

- **`azure-pipelines.yml`**: Bump the framework ref to `v0.7.0`. No template parameter changes are needed; existing `workspace: EU` or `workspace: US` consumers keep resolving to the same `DBX_FND_<workspace>_<env>` variable groups via the new default `variableGroupPrefix` of `DBX_FND`.
  ```yaml
  # Before
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.6.0
  # After
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.7.0
  ```

### Optional adoption

- **`variableGroupPrefix` parameter**: Override the default `DBX_FND` prefix to point the pipeline at a different variable group family. The pipeline loads `<variableGroupPrefix>_<workspace>_<env>` in every stage.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: EU
      environment: dev
      variableGroupPrefix: 'DBX_MYTEAM'
  ```

- **`workspace` parameter accepts any value**: Set `workspace` to a new geography (for example `JP`) without a framework change, provided the matching `<variableGroupPrefix>_<workspace>_<env>` variable group exists in ADO.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: JP
      environment: dev
  ```

- **`pythonVersion` parameter**: Pin the Python version used by the pipeline agent. Allowed values are `3.11` and `3.12`. Default is `3.12`.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      pythonVersion: '3.11'
  ```

- **`preDeploySteps` parameter**: Inject custom steps that run in every `Deploy*` stage before the bundle deploy. Typical use: env-specific source file substitution, pre-flight checks.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      preDeploySteps:
        - task: Bash@3
          displayName: Resolve dashboard variables
          inputs:
            targetType: inline
            script: |
              cd $(Pipeline.Workspace)/bundle_source
              bash scripts/replace_dashboard_vars.sh ${{ parameters.environment }}
  ```

- **`postDeploySteps` parameter**: Inject custom steps that run in every `Deploy*` stage after the bundle deploy. Typical use: notifications, smoke tests, tagging.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      postDeploySteps:
        - bash: |
            echo "deploy complete for ${{ parameters.environment }}"
          displayName: Post-deploy notify
  ```

<a id="v0.6.0"></a>
## v0.6.0

### Required actions

- **`azure-pipelines.yml`**: Bump the framework ref to `refs/tags/v0.6.0`.
  ```yaml
  # Before
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.5.0
  # After
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.6.0
  ```

- **Pipeline variable group authorization**: PR validation in `databricks-dab.yml` now runs three jobs (`ValidateDev`, `ValidateVal`, `ValidatePrd`) and pulls one variable group per job. The pipeline needs `Use` access to all three groups, not just the val group as before. In ADO, grant the pipeline access to `DBX_FND_<workspace>_DEV`, `DBX_FND_<workspace>_VAL`, and `DBX_FND_<workspace>_PRD` (or the equivalents resolved by `variableGroupName` / `variableGroupPrefix`). Without this, the first PR build after the upgrade pauses on "waiting for review" for the missing groups.

- **`bundle/targets.yml`** (DAB consumers): Remove any user or group `CAN_MANAGE` permission from the `val` and `prd` targets. `ValidateVal` and `ValidatePrd` now run `validate_bundle_permissions.py` against the validate output and fail the PR build if any `user_name` or `group_name` carries `CAN_MANAGE`. Service principal `CAN_MANAGE` entries are allowed.
  ```yaml
  # Before
  targets:
    val:
      permissions:
        - user_name: a1234567@astellas.com
          level: CAN_MANAGE
        - group_name: my_team_group
          level: CAN_MANAGE
        - service_principal_name: 00000000-0000-0000-0000-000000000000
          level: CAN_MANAGE
  # After
  targets:
    val:
      permissions:
        - user_name: a1234567@astellas.com
          level: CAN_VIEW
        - group_name: my_team_group
          level: CAN_VIEW
        - service_principal_name: 00000000-0000-0000-0000-000000000000
          level: CAN_MANAGE
  ```

- **`resources/__init__.py`** (DAB consumers that previously held local copies of `metadata_dlt_pipeline_loader.py` and `yaml_volume_sync_job_loader.py` under `resources/`): Delete the two local loader files and import the loaders from the new `astellas_cicd_dabs` package instead. CI installs the package automatically before bundle validate and deploy via `install-dabs-helper.yml`.
  ```python
  # Before
  from resources import metadata_dlt_pipeline_loader, yaml_volume_sync_job_loader
  # After
  from astellas_cicd_dabs import metadata_dlt_pipeline_loader, yaml_volume_sync_job_loader
  ```

- **`pyproject.toml`** (DAB consumers, local dev only): To run `databricks bundle validate` locally after dropping the in-repo loaders, install the helper package from the framework checkout.
  ```bash
  pip install path/to/astellas_cicd_framework/scripts/dabs_helpers
  ```

### Optional adoption

_No new optional features._

<a id="v0.5.0"></a>
## v0.5.0

### Required actions

- **`azure-pipelines.yml`**: Remove the `variableGroupName` parameter from the `databricks-dab.yml` template reference. The template now resolves the variable group from `workspace` alone (`DBX_FND_EU_*` or `DBX_FND_US_*`).
  ```yaml
  # Before
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: EU
      environment: dev
      variableGroupName: DBX_FND_EU_DEV
  # After
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: EU
      environment: dev
  ```

- **`azure-pipelines.yml`**: If you relied on the PR Validation stage loading the `_DEV` or `_PRD` variable group, switch your validation to expect the `_VAL` group instead. PR Validation now always loads `DBX_FND_<workspace>_VAL` regardless of `environment`.

### Optional adoption

- **`databricksClientId` parameter**: Pass a per-project Databricks service principal client ID instead of the default carried by the workspace variable group. Useful when SPN federation policy limits prevent reusing the shared SPN.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: EU
      environment: dev
      databricksClientId: '00000000-0000-0000-0000-000000000000'
  ```

<a id="v0.4.2"></a>
## v0.4.2

### Required actions

- **`pyproject.toml`**: Update Python version constraints to allow 3.12, since `setup_python.sh` now seeds Python 3.12.13 on the agent toolcache instead of 3.11.14.
  ```toml
  # Before
  [project]
  requires-python = ">=3.11,<3.12"
  # After
  [project]
  requires-python = ">=3.12,<3.13"
  ```

### Optional adoption

_No new optional features._

<a id="v0.4.1"></a>
## v0.4.1

### Required actions

- **`azure-pipelines.yml`**: Bump the framework `ref` to `refs/tags/v0.4.1`.
  ```yaml
  # Before
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.4.0
  # After
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.4.1
  ```

### Optional adoption

- **`variableGroupName` parameter**: Override the default variable group selection in `databricks-dab.yml` with a single named group used across all stages (PR validation, dev, val, prd). Default remains `''`, which keeps the built-in `DBX_FND_<workspace>_<env>` resolution. The built-in resolution for PR validation now also covers `dev` and `prd` environments, not just `val`.
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: EU
      environment: dev
      variableGroupName: 'MY_CUSTOM_GROUP'
  ```

<a id="v0.4.0"></a>
## v0.4.0

### Required actions

- **`azure-pipelines.yml`**: Bump the framework ref to `v0.4.0`.
  ```yaml
  # Before
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.3.0
  # After
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.4.0
  ```

- **`azure-pipelines.yml`** (python-wheel consumers only): Pass `environment` (`dev` | `val` | `prd`) to select the target. The single `Deploy` stage no longer exists; only the stage matching `environment` runs. Run separate pipelines for dev, val, and prd, or parameterize at queue time.
  ```yaml
  # Before
  extends:
    template: templates/pipelines/python-wheel.yml@cicdFramework
    parameters:
      workspace: ALL
      runTests: true
  # After
  extends:
    template: templates/pipelines/python-wheel.yml@cicdFramework
    parameters:
      environment: dev        # dev | val | prd
      workspace: ALL
      runTests: true
  ```

- **`azure-pipelines.yml`** (python-wheel consumers only): Strip the `/Volumes/platform_assets/` prefix from `volumePath`. The template now prepends `/Volumes/platform_assets_{env}/` based on `environment`. If you keep the absolute path, the upload target will be wrong.
  ```yaml
  # Before
  parameters:
    volumePath: /Volumes/platform_assets/library_management/python_wheels
  # After
  parameters:
    volumePath: library_management/python_wheels
  ```

- **`APPROVERS`** (python-wheel consumers deploying to prd): Add this file at the repo root with a `# PRODUCTION DEPLOYMENT APPROVER(S)` section listing individual Astellas emails. `DeployPrd` resolves approvers from this file and fails if the section is missing or empty.
  ```bash
  # PRODUCTION DEPLOYMENT APPROVER(S)
  a1234567@astellas.com
  a7654321@astellas.com
  ```

### Optional adoption

- **Pre-release version skip in `TagRelease`**: Versions in `pyproject.toml` containing `beta` or `dev` no longer create a `v<version>` tag. To publish a pre-release through the pipeline without tagging, include `beta` or `dev` in the version string (for example `1.0.0-beta1`).

<a id="v0.3.0"></a>
## v0.3.0

### Required actions

- **`azure-pipelines.yml`**: Bump the framework `ref` to `refs/tags/v0.3.0`.
  ```yaml
  # Before
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.2.0
  # After
  resources:
    repositories:
      - repository: cicdFramework
        type: git
        name: ENABLEMENTX Data Foundations and Platforms/astellas_cicd_framework
        ref: refs/tags/v0.3.0
  ```

- **Production release tags**: Switch from `v*` tags to calver `release/*` tags. The `DeployPrd` stage no longer triggers on `refs/tags/v*`. Tags must match `release/YYYYMMDD.N` (e.g. `release/20260301.1`) where `N` starts at 1 and increments for same-day reissues. The pipeline now validates format and ordering: a new tag must be newer than the latest existing tag in the same namespace.
  ```bash
  # Before
  git tag v1.4.0
  git push origin v1.4.0
  # After
  git tag release/20260301.1
  git push origin release/20260301.1
  ```

### Optional adoption

- **`projectPath` parameter (multi-project repos)**: Set `projectPath` to a subfolder name to scope all paths and tag conditions to that subfolder. Source publishes from `<repo>/<projectPath>/`, the `APPROVERS` file is read from `<projectPath>/APPROVERS`, and production tags use `release/<projectPath>/YYYYMMDD.N` (e.g. `release/alpha/20260301.1`). Tag ordering is enforced per project. Default remains `''` (single-project layout).
  ```yaml
  extends:
    template: templates/pipelines/databricks-dab.yml@cicdFramework
    parameters:
      workspace: EU
      environment: prd
      projectPath: 'alpha'
  ```

<a id="v0.2.0"></a>
## v0.2.0

### Required actions

_No consumer action required._

### Optional adoption

- **`templates/pipelines/python-wheel.yml`**: New pipeline template for building a Python wheel with `uv`, uploading it to a Databricks Unity Catalog volume per workspace, and tagging the release from `pyproject.toml`. Adopt by adding a wheel pipeline `azure-pipelines.yml` that extends the template. Requires `pyproject.toml` at the repo root, OIDC-enabled variable groups (`DBX_FND_EU_DEV`, `DBX_FND_US_DEV`), and write access to the target volume.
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

<a id="v0.1.2"></a>
## v0.1.2

### Required actions

_No consumer action required._

### Optional adoption

- **Drop `[dev]` extras from `pyproject.toml`**: PR validation no longer runs `ruff check` or `pytest tests`, and it now installs the consumer package with `pip install -e .` (no `[dev]` extras). If `ruff` and `pytest` were declared only to satisfy the pipeline, they can be removed.
  ```toml
  # Before
  [project.optional-dependencies]
  dev = ["ruff", "pytest"]
  # After
  # (section removed if no other tooling depends on it)
  ```
- **Bundle plan against `val` in PR validation**: PR builds now run `bundle plan -t val` after `bundle validate -t val`. No consumer change is required to pick this up; the new step surfaces diff output in the PR build log. To benefit, ensure the `val` target in `bundle/targets.yml` resolves cleanly for the PR build's federated identity.

<a id="v0.1.1"></a>
## v0.1.1

### Required actions

_No consumer action required._

### Optional adoption

- **Manual dev deploy from a feature branch**: Queue `azure-pipelines.yml` manually with `environment=dev` from any `refs/heads/*` branch to run the `BuildArtifact` and `DeployDev` stages. Previously both stages ran only from `refs/heads/main` (or a `refs/tags/v*` ref for `BuildArtifact`). No pipeline change is needed: in the ADO UI, pick the feature branch and set `environment` to `dev` at queue time.
