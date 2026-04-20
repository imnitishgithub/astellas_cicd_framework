from databricks.bundles.core import Bundle, Resources


JOB_KEY = "sync_transformation_framework_yamls"


def _job_resource(bundle: Bundle) -> dict:

    return {
        "name": JOB_KEY,
        "tasks": [
            {
                "task_key": "sync_yaml_files_to_volume",
                "notebook_task": {
                    "notebook_path": "/Workspace/Shared/astellas_engine_utilities/sync_transformation_yamls",
                    "base_parameters": {
                        "env": "${bundle.target}",
                        "workspace_root": "${workspace.file_path}",
                        "yaml_volume_root": "${var.transformation_framework_yaml}",
                    },
                },
            }
        ],
    }


def load_resources(bundle: Bundle) -> Resources:
    resources = Resources()
    resources.add_job(JOB_KEY, _job_resource(bundle))
    return resources
