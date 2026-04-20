# astellas_cicd_dabs

Shared DAB loader modules for Astellas Databricks consumer repos.

## Modules

- `metadata_dlt_pipeline_loader`: builds ingestion and transformation DLT pipelines plus their orchestration jobs from a consumer's `config/pipeline_config.tsv`.
- `yaml_volume_sync_job_loader`: builds the job that syncs transformation YAML definitions from a consumer repo to the Databricks Volume at deploy time.

## Usage

From a consumer's `resources/__init__.py`:

```python
from astellas_cicd_dabs import metadata_dlt_pipeline_loader, yaml_volume_sync_job_loader
```

## Installation

Pip-installable from the repo checkout:

```
pip install path/to/scripts/dabs_helpers
```

In CI, the package is installed automatically by `templates/steps/install-dabs-helper.yml` before bundle validate and deploy.
