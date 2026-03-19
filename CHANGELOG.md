# Changelog

All notable changes to the CI/CD framework are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [v0.4.0]

### Added

- `environment` parameter (`dev` | `val` | `prd`) to `python-wheel.yml` — mirrors `databricks-dab.yml` pattern
- `DeployVal` stage: uploads wheel to `platform_assets_val`; gated to `main` branch or manual trigger
- `DeployPrd` stage: uploads wheel to `platform_assets_prd`; gated to `main` branch with `ManualValidation` approval (reads `APPROVERS` file)
- `versionStep` to extract wheel version from `pyproject.toml` within the pipeline

### Changed

- `BuildArtifact` stage renamed to `PublishArtifact`
- Single `Deploy` stage split into `DeployDev`, `DeployVal`, `DeployPrd`
- Volume paths constructed per-env inside the template: `platform_assets_{env}/<volumePath>`
- `volumePath` parameter default changed from `/Volumes/platform_assets/library_management/python_wheels` to `library_management/python_wheels` (env prefix applied by template)
- `TagRelease` stage skips pre-release versions (`beta`, `dev` in version string)
- `TagRelease` stage now depends on all three deploy stages
- Dropped unreliable `stageDependencies` output variable checks from stage conditions

## [v0.3.0]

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

[v0.4.0]: https://dev.azure.com/AstellasIT/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.3.0&targetVersion=GTv0.4.0
[v0.3.0]: https://dev.azure.com/AstellasIT/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.2.0&targetVersion=GTv0.3.0
[v0.2.0]: https://dev.azure.com/AstellasIT/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.1.2&targetVersion=GTv0.2.0
[v0.1.2]: https://dev.azure.com/AstellasIT/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.1.1&targetVersion=GTv0.1.2
[v0.1.1]: https://dev.azure.com/AstellasIT/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework/branchCompare?baseVersion=GTv0.1.0&targetVersion=GTv0.1.1
[v0.1.0]: https://dev.azure.com/AstellasIT/ENABLEMENTX%20Data%20Foundations%20and%20Platforms/_git/astellas_cicd_framework?version=GTv0.1.0
