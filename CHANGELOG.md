# Changelog

All notable changes to the CI/CD framework are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Manual approval in deploy stage of `databricks-dab.yml` when the bundle plan has destructive actions.

### Removed

- `templates/steps/databricks-bundle-deploy.yml`: replaced by `bundle-plan-step.yml` and `bundle-deploy-step.yml`.

## [v0.8.0] - 2026-05-14

> See [UPGRADE.md#v0.8.0](UPGRADE.md#v0.8.0) for required consumer changes.

### Added

- `scripts/ado/validate_approvers.sh`: PR fails on a broken `APPROVERS` file (missing file, missing header, empty REQUIRED/PRODUCTION section, or unknown ADO identity).
- `scripts/ado/validate_framework_pin.sh`: PR fails if `cicdFramework` is pinned to a branch instead of a release tag.
- `table_update` trigger type: fires the job when listed Unity Catalog tables change.
- `domain`, `subdomain`, `region` tags on pipelines and jobs, sourced from `domain_tag`, `subdomain_tag`, `region_tag` bundle variables.
- `transformation.output_sql_path` on transformation pipelines, sourced from the `output_generated_sql` bundle variable.
- `astellas_deployment_mode` bundle variable: any value other than `production_mode` suffixes the metadata table with `_<target>`, so dev branches don't write to prod state.
- Region-aware cluster sizing: `region: us` picks AMD nodes (`Standard_D*ads_v5`); other regions stay on Intel.

### Changed

- `templates/steps/pr-validate-step.yml`: runs the framework pin and `APPROVERS` checks before bundle validate.
- Pipeline clusters allow non-admin users to view logs.
- Pipeline cluster presets resized: `small` 2 -> 3 workers, `large` 10 -> 8.
- Job clusters use the row's `cluster_key` instead of always `medium`.

### Renamed

- `templates/steps/bundle-validate-step.yml` -> `templates/steps/pr-validate-step.yml`.

## [v0.7.0] - 2026-04-27

> See [UPGRADE.md#v0.7.0](UPGRADE.md#v0.7.0) for required consumer changes.

### Added
- `variableGroupPrefix` parameter on `databricks-dab.yml`: lets consumers define the variable group prefix (default `'DBX_FND'`).
- `pythonVersion` parameter on `databricks-dab.yml`: pins the Python version (`3.11` or `3.12`) used by the pipeline agent.
- `preDeploySteps` parameter on `databricks-dab.yml`: custom steps to run in each `Deploy*` stage before the bundle deploy. Typical use: env-specific source file substitution, pre-flight checks.
- `postDeploySteps` parameter on `databricks-dab.yml`: custom steps to run in each `Deploy*` stage after the bundle deploy. Typical use: notifications, smoke tests, tagging.

### Changed
- `scripts/ado/setup_python.sh` accepts an optional third positional arg for Python version.
- `workspace` parameter on `databricks-dab.yml` now accepts any value (not limited to `EU` or `US`); variable group is resolved as `<variableGroupPrefix>_<workspace>_<env>`. New geographies (e.g. `JP`) require no framework change.

## [v0.6.0] - 2026-04-16

> See [UPGRADE.md#v0.6.0](UPGRADE.md#v0.6.0) for required consumer changes.

### Added                                                                  

- Per-env validation jobs (`ValidateDev`, `ValidateVal`, `ValidatePrd`) in `databricks-dab.yml`
- `templates/steps/bundle-validate-step.yml` step template: runs `bundle validate` + `bundle plan`
- `scripts/ado/validate_bundle_permissions.py`: blocks user/group `CAN_MANAGE` on val/prd, allows SP `CAN_MANAGE`
- `scripts/dabs_helpers/` — new `astellas_cicd_dabs` Python package with shared DAB loader modules (`metadata_dlt_pipeline_loader`, `yaml_volume_sync_job_loader`), relocated from `databricks_repo_template/resources/` so consumer repos no longer hold their own copies
- `templates/steps/install-dabs-helper.yml` — pip-installs `astellas_cicd_dabs` before bundle validate/deploy
 
### Changed

- `run_bundle_command.sh`: `validate` outputs `bundle_validate_<target>.json`, consumed by the permission check
- Pin Databricks CLI to `v0.297.2`
- `bundle-validate-step.yml` and `databricks-bundle-deploy.yml` now install the `astellas_cicd_dabs` helper before running bundle commands

## [v0.5.0] - 2026-04-09

> See [UPGRADE.md#v0.5.0](UPGRADE.md#v0.5.0) for required consumer changes.

### Added

- `databricksClientId` parameter in `databricks-dab.yml`, which allows per-project Databricks service principals, addressing the limit of SPN federation policy in Databricks

## [v0.4.0] - 2026-03-19

> See [UPGRADE.md#v0.4.0](UPGRADE.md#v0.4.0) for required consumer changes.

### Added

- `environment` parameter (`dev` | `val` | `prd`) to `python-wheel.yml` — mirrors `databricks-dab.yml` pattern
- `DeployVal` and `DeployPrd` stages with per-env volume targets (`platform_assets_val/prd`) and appropriate gates (`main`-only; prd requires `APPROVERS` approval)

### Changed

- `BuildArtifact` → `PublishArtifact`; single `Deploy` → `DeployDev` / `DeployVal` / `DeployPrd`
- `volumePath` default is now the relative path only (`library_management/python_wheels`); env prefix prepended by template
- `TagRelease` skips pre-release versions and depends on all three deploy stages

## [v0.3.0] - 2026-03-16

> See [UPGRADE.md#v0.3.0](UPGRADE.md#v0.3.0) for required consumer changes.

### Added

- `projectPath` parameter for multi-project repo support in `databricks-dab.yml`
- Calver release tags (`release/YYYYMMDD.N`) for DAB production deployments
- `validate_release_tag.sh` — enforces tag format and ordering
- `setup_python.sh` — unified toolcache + venv setup, replaces `seed_python_toolcache.sh`
- PR validation pipeline (`azure-pipelines.yml`) with shell script test suite
- `tests/` directory with 55 test cases across 6 suites

### Changed

- Production tag gate from `refs/tags/v*` to `refs/tags/release/*`
- Multi-project production tags use `release/<project>/YYYYMMDD.N`
- `PublishSource` stage renamed from `BuildArtifact` (DAB template only publishes source)
- Two pipeline steps (toolcache + venv) consolidated into single `setup_python.sh` call

### Fixed

- `resolve_prd_approvers.sh` outputs comma-separated list for `ManualValidation@1`

### Removed

- `seed_python_toolcache.sh` (replaced by `setup_python.sh`)

## [v0.2.0] - 2026-03-12

### Added

- `python-wheel.yml` pipeline template (build, deploy to Databricks Volume, auto-tag)
- `python-wheel-deploy.yml` step template
- `build_wheel.sh` and `upload_wheel.sh` helper scripts

### Changed

- README rewritten with quick-start examples for both DAB and wheel templates

## [v0.1.2] - 2026-03-03

### Changed

- Simplified PR validation to bundle validate + plan only

## [v0.1.1] - 2026-02-20

### Added

- Bundle summary step during deploy
- Manual dev deploy from non-main branches

### Fixed

- Python dependency installation in deploy stages
- Agent Python setup via venv instead of `UsePythonVersion`
- Toolcache seeding order (before venv creation)

## [v0.1.0] - 2026-02-16

### Added

- `databricks-dab.yml` pipeline template (validate, build, deploy dev/val/prd)
- `databricks-bundle-deploy.yml` step template with post-deploy job support
- OIDC-based Databricks authentication
- Production deployment gating with `APPROVERS` file and `ManualValidation`
- Helper scripts: `seed_python_toolcache.sh`, `install_databricks_cli.sh`, `run_bundle_command.sh`, `get_databricks_oidc_token.sh`

[v0.8.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.6.0&targetVersion=GTv0.8.0
[v0.7.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.6.0&targetVersion=GTv0.7.0
[v0.6.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.5.0&targetVersion=GTv0.6.0
[v0.5.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.4.0&targetVersion=GTv0.5.0
[v0.4.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.3.0&targetVersion=GTv0.4.0
[v0.3.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.2.0&targetVersion=GTv0.3.0
[v0.2.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.1.2&targetVersion=GTv0.2.0
[v0.1.2]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.1.1&targetVersion=GTv0.1.2
[v0.1.1]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.1.0&targetVersion=GTv0.1.1
[v0.1.0]: https://dev.azure.com/Astellas-DigitalX/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework?version=GTv0.1.0
