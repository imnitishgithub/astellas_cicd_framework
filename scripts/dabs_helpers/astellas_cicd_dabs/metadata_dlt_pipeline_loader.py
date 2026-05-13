from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Dict, List, Optional

import pandas as pd
from databricks.bundles.core import Bundle, Resources
from databricks.bundles.pipelines import (
    PipelineCluster,
    PipelineClusterAutoscale,
    PipelineClusterAutoscaleMode,
)

# ----------------------------
# Config model
# ----------------------------
@dataclass(frozen=True)
class PipelineRow:
    pipeline_group: str
    requires_fivetran: str
    requires_ingestion: str
    requires_transformation: str
    trigger_type: str
    cron_schedule: Optional[str]
    file_arrival_trigger_options: Dict[str, Any]
    secret_scope_s3: Optional[str]
    cluster_key: Optional[str]
    notifications_type: Optional[str]
    notifications_value: Any
    pipeline_config: Dict[str, Any]


####################### Pipeline Cluster Configuration #######################

DEFAULT_PIPELINE_NODE = "Standard_D4ds_v5"
ENHANCED = PipelineClusterAutoscaleMode("ENHANCED")


def _pipeline_cluster(
    node_type_id: str,
    min_workers: int,
    max_workers: int,
    policy_id: Optional[str] = None,
) -> PipelineCluster:
    policy = (policy_id or "").strip()
    return PipelineCluster(
        node_type_id=node_type_id,
        autoscale=PipelineClusterAutoscale(
            min_workers=min_workers,
            max_workers=max_workers,
            mode=ENHANCED,
        ),
        policy_id=policy if policy else None,
        spark_conf={"spark.databricks.acl.needAdminPermissionToViewLogs":"false"}
    )


PIPELINE_PRESETS = {"small": 3, "medium": 5, "large": 8}


####################### Pipeline Cluster Resolution #######################

SERVERLESS_KEYS = {"", "serverless", "srvls", "none", "null", "default"}

def is_serverless_key(cluster_key: Optional[str]) -> bool:
    if cluster_key is None:
        return True
    return cluster_key.strip().lower() in SERVERLESS_KEYS

def resolve_pipeline_cluster(
    cluster_key: Optional[str],
    *,
    policy_id: Optional[str] = None,
    node_type_id: str = DEFAULT_PIPELINE_NODE,
    region: Optional[str] = None
) -> Optional[PipelineCluster]:
    """
    Returns a PipelineCluster object for a given cluster_key.
    - If cluster_key is blank/None/'serverless' -> None (caller should set serverless=True)
    - Else returns a PipelineCluster from PIPELINE_PRESETS.
    """
    if is_serverless_key(cluster_key):
        return None
    key = cluster_key.strip().lower()
    max_workers = PIPELINE_PRESETS.get(key)
    cluster_parameters = _assign_cluster_values(key, region)
    if max_workers is None:
        return None
    return _pipeline_cluster(
        node_type_id=cluster_parameters["node_type"],
        min_workers=cluster_parameters["min_workers"],
        max_workers=cluster_parameters["max_workers"],
        policy_id=policy_id,
    )

def valid_pipeline_cluster_keys() -> List[str]:
    """Helpful for validation / error messages."""
    return sorted(list(PIPELINE_PRESETS.keys()))

# ----------------------------
# Loader (pipeline-level TSVs)
# ----------------------------
class PipelineConfigLoader:
    REQUIRED_COLUMNS = [
        "pipeline_group",
        "requires_fivetran",
        "requires_ingestion",
        "requires_transformation",
        "trigger_type",
        "cron_schedule",
        "file_arrival_trigger_options",
        "secret_scope_s3",
        "cluster_key",
        "notifications_type",
        "notifications_value",
        "pipeline_config",
    ]

    def __init__(self, config_dir: str = "config/"):
        self.config_dir = Path(config_dir)

    def _discover_tsvs(self) -> List[Path]:
        if not self.config_dir.exists():
            return []
        files = sorted(self.config_dir.glob("*.tsv"))
        out = []
        for f in files:
            n = f.name.lower()
            if n.startswith(".") or n.startswith("_") or n.endswith(
                (".bak", ".backup", ".tmp", "~")
            ):
                continue
            out.append(f)
        return out

    def load(self) -> pd.DataFrame:
        tsvs = self._discover_tsvs()
        if not tsvs:
            raise FileNotFoundError(
                f"No .tsv files found under {self.config_dir}"
            )

        dfs: List[pd.DataFrame] = []
        for f in tsvs:
            df = pd.read_csv(f, sep="\t", dtype=str).fillna("")
            missing = [c for c in self.REQUIRED_COLUMNS if c not in df.columns]
            if missing:
                raise ValueError(
                    f"Missing required columns in {f}: {missing}"
                )
            df["_config_source"] = str(f)
            dfs.append(df)

        merged = pd.concat(dfs, ignore_index=True)
        merged = (
            merged.sort_values(by=["_config_source"])
            .drop_duplicates(subset=["pipeline_group"], keep="last")
            .reset_index(drop=True)
        )
        return merged.drop(columns=["_config_source"])
    
    @staticmethod
    def _parse_json_maybe(s: Any, *, default: Any) -> Any:
        if s is None:
            return default
        txt = str(s).strip()
        if txt == "" or txt.lower() == "null":
            return default
        if isinstance(s, (dict, list)):
            return s
        try:
            return json.loads(txt)
        except Exception:
            return txt
    def to_rows(self, df: pd.DataFrame) -> List[PipelineRow]:
        rows: List[PipelineRow] = []
        for _, r in df.iterrows():
            pipeline_group = str(r["pipeline_group"]).strip()
            if not pipeline_group:
                raise ValueError("pipeline_group cannot be blank")

            notifications_value = self._parse_json_maybe(
                r["notifications_value"], default=None
            )
            pipeline_config = self._parse_json_maybe(
                r["pipeline_config"], default={}
            )
            file_arrival_trigger_options = self._parse_json_maybe(
                r["file_arrival_trigger_options"], default={}
            )
            if not isinstance(pipeline_config, dict):
                pipeline_config = {}
            if not isinstance(file_arrival_trigger_options, dict):
                file_arrival_trigger_options = {}

            rows.append(
                PipelineRow(
                    pipeline_group=pipeline_group,
                    requires_fivetran=str(r["requires_fivetran"]).strip(),
                    requires_ingestion=str(r["requires_ingestion"]).strip(),
                    requires_transformation=str(r["requires_transformation"]).strip(),
                    trigger_type=str(r["trigger_type"]).strip(),
                    cron_schedule=(str(r["cron_schedule"]).strip() or None),
                    file_arrival_trigger_options=file_arrival_trigger_options,
                    secret_scope_s3=(str(r["secret_scope_s3"]).strip() or None),
                    cluster_key=(str(r["cluster_key"]).strip() or None),
                    notifications_type=(
                        str(r["notifications_type"]).strip() or None
                    ),
                    notifications_value=notifications_value,
                    pipeline_config=pipeline_config,
                )
            )
        return rows

# ----------------------------
# Helpers
# ----------------------------

def _assign_cluster_values(cluster_key: Optional[str], region: str = None):
    """
    Based on cluster key return cluster values
    """
    prefix = "a" if region == "us" else ""
    if str(cluster_key).lower() == "small":
        node_type = f"Standard_D4{prefix}ds_v5"
        driver_node_type_id = f"Standard_D4{prefix}ds_v5"
        min_workers = 1
        max_workers = 3
    elif str(cluster_key).lower() == "large":
        node_type = f"Standard_D16{prefix}ds_v5"
        driver_node_type_id = f"Standard_D16{prefix}ds_v5"
        min_workers = 1
        max_workers = 8
    else:
        node_type = f"Standard_D8{prefix}ds_v5"
        driver_node_type_id = f"Standard_D8{prefix}ds_v5"
        min_workers = 1
        max_workers = 5
    return {
        "node_type": node_type,
        "driver_node_type_id": driver_node_type_id,
        "min_workers": min_workers,
        "max_workers": max_workers,
    }

def _bundle_bool(bundle: Bundle, name: str, default: bool = True) -> bool:
    v = bundle.variables.get(name, default)
    if isinstance(v, bool):
        return v
    if v is None:
        return default
    s = str(v).strip().lower()
    if s in {"true", "1", "yes", "y", "on"}:
        return True
    if s in {"false", "0", "no", "n", "off"}:
        return False
    return default

def _normalize_email_list(v: Any) -> List[str]:
    if v is None:
        return []
    if isinstance(v, str):
        parts = [p.strip() for p in v.split(",")]
        return [p for p in parts if p]
    if isinstance(v, list):
        return [str(x).strip() for x in v if str(x).strip()]
    return [str(v).strip()] if str(v).strip() else []


def _int_maybe(v: Any) -> Optional[int]:
    if v is None:
        return None
    txt = str(v).strip()
    if txt == "":
        return None
    try:
        return int(txt)
    except Exception as e:
        raise ValueError(f"Expected integer, got '{v}'") from e

def _apply_schedule(
    resource: Dict[str, Any],
    trigger_type: str,
    cron: Optional[str],
    file_arrival_trigger_options: Optional[Dict[str, Any]],
) -> None:
    """
    Apply scheduling/trigger configuration to a job resource.
    Supports cron_schedule and file_arrival trigger types.
    """
    if not trigger_type:
        return
    
    t_type = trigger_type.strip().lower()

    if t_type in {"cron_schedule", "cron", "schedule"}:
        if not cron:
            raise ValueError(
                "trigger_type is cron_schedule but cron_schedule is empty"
            )
        resource["schedule"] = {
            "quartz_cron_expression": cron,
            "timezone_id": "UTC",
            "pause_status": "PAUSED",
        }
        return
    
    if t_type in {"file_arrival", "file-arrival", "filearrival"}:
        opts = dict(file_arrival_trigger_options or {})
        url = str(opts.get("url") or opts.get("path") or "").strip()
        if not url:
            raise ValueError(
                "trigger_type is file_arrival but url/path is empty"
            )

        file_arrival_cfg: Dict[str, Any] = {"url": url}
        mt = _int_maybe(opts.get("min_time_between_triggers_seconds"))
        if mt is None:
            mt = 120
        file_arrival_cfg["min_time_between_triggers_seconds"] = mt

        wa = _int_maybe(opts.get("wait_after_last_change_seconds"))
        if wa is None:
            wa = 600
        file_arrival_cfg["wait_after_last_change_seconds"] = wa

        resource["trigger"] = {
            "file_arrival": file_arrival_cfg,
            "pause_status": "UNPAUSED",
        }
        resource.pop("schedule", None)
        return
    
    if t_type in {"table_update", "table-update", "tableupdate"}:
        # Accepts either:
        #   - A plain list of table names: ["catalog.schema.table1", "catalog.schema.table2"]
        #   - A dict with optional overrides: {"table_names": [...], "condition": "...", ...}
        opts = file_arrival_trigger_options or {}

        # If input is already a list, treat it as table_names directly
        if isinstance(opts, list):
            table_names = [str(t).strip() for t in opts if str(t).strip()]
        elif isinstance(opts, dict):
            table_names = opts.get("table_names", [])
            if isinstance(table_names, str):
                table_names = [t.strip() for t in table_names.split(",") if t.strip()]
        else:
            table_names = []

        if not table_names:
            raise ValueError(
                "trigger_type is table_update but no table names provided. "
                "Set file_arrival_trigger_options to a JSON list of table names."
            )

        # Defaults: ANY_UPDATED, 120s min between triggers, 60s wait after last change
        condition = "ANY_UPDATED"
        min_time = 120
        wait_after = 60

        # Allow overrides if dict was provided
        if isinstance(opts, dict):
            condition = str(opts.get("condition", condition)).strip().upper()
            min_time = _int_maybe(opts.get("min_time_between_triggers_seconds")) or min_time
            wait_after = _int_maybe(opts.get("wait_after_last_change_seconds")) or wait_after

        resource["trigger"] = {
            "table_update": {
                "table_names": table_names,
                "condition": condition,
                "min_time_between_triggers_seconds": min_time,
                "wait_after_last_change_seconds": wait_after,
            },
            "pause_status": "UNPAUSED",
        }
        resource.pop("schedule", None)
        return
    raise ValueError(f"Unsupported trigger_type='{trigger_type}'")

def _apply_notifications(
    resource: Dict[str, Any],
    notifications_type: Optional[str],
    notifications_value: Any,
) -> None:
    """
    Apply notifications configuration to a job resource.
    Supports email and webhook notification types.
    """
    if not notifications_type:
        return
    
    n_type = notifications_type.strip().lower()

    if n_type == "email":
        emails = _normalize_email_list(notifications_value)
        if emails:
            resource["email_notifications"] = {
                "on_success": emails,
                "on_failure": emails,
            }
        return

    if n_type == "webhook":
        values = _normalize_email_list(notifications_value)
        if len(values) != 1:
            raise ValueError(
                "notifications_value must contain exactly one webhook id "
                "when notifications_type='webhook'"
            )
        webhook = {"id": values[0]}
        resource["webhook_notifications"] = {
            "on_success": [webhook],
            "on_failure": [webhook],
        }
        return

    raise ValueError(
        f"notifications_type must be 'email' or 'webhook', got '{n_type}'"
    )

def _apply_cluster(
    pipeline: Dict[str, Any],
    cluster_key: Optional[str],
    policy_id: Optional[str] = None,
    region: Optional[str] = None
) -> None:
    """
    Uses resolve_pipeline_cluster().
    - blank/serverless => serverless pipeline
    - otherwise => attach pipeline cluster preset
    """
    pc = resolve_pipeline_cluster(cluster_key, policy_id=policy_id, region=region)
    if pc is None:
        pipeline["serverless"] = True
        pipeline.pop("clusters", None)
        pipeline.pop("cluster", None)
        return
    pipeline["serverless"] = False
    pipeline["clusters"] = [pc]

def _merge_pipeline_config(
    conf: Dict[str, Any], pipeline_config: Dict[str, Any]
) -> Dict[str, Any]:
    """Merge key/value pairs from pipeline_config into base configuration."""
    merged = dict(conf)
    for k, v in (pipeline_config or {}).items():
        merged[k] = v
    return merged

# ----------------------------
# Job cluster definition for job tasks
# ----------------------------

JOB_CLUSTER_SPARK_VERSION = "16.4.x-scala2.13"

def _build_job_clusters(
    policy_id: Optional[str] = None,
    cluster_key: Optional[str] = None,
    region: Optional[str] = None
) -> List[Dict[str, Any]]:
    """
    Builds the job-level cluster definitions.
    These are referenced by tasks via job_cluster_key.
    """
    clusters = []
    
    
    cluster_parameters = _assign_cluster_values(
        cluster_key=cluster_key, region=region
        )
    
    new_cluster = {
        "spark_version": "16.4.x-scala2.13",
        "node_type_id": cluster_parameters["node_type"],
        "driver_node_type_id": cluster_parameters["driver_node_type_id"],
        "autoscale": {
            "min_workers": cluster_parameters["min_workers"],
            "max_workers": cluster_parameters["max_workers"],
        },
        "spark_conf": {
            "spark.databricks.hive.metastore.glueCatalog.enabled": "false"
        }
    }
    if policy_id:
        new_cluster["policy_id"] = policy_id
    clusters.append(
        {
            "job_cluster_key": cluster_key,
            "new_cluster": new_cluster,
        }
    )
    return clusters

# ----------------------------
# Task builders
# ----------------------------

def _build_ingestion_framework_wheel_path_(version: str, target: str) -> str:
    return (
        f"/Volumes/platform_assets_{target}/library_management/python_wheels/"
        f"astellas_ingestion_framework-{version}-py3-none-any.whl"
    )

def _build_transformation_framework_wheel_path(version: str, target: str) -> str:
    return (
        f"/Volumes/platform_assets_{target}/library_management/python_wheels/"
        f"astellas_transformation_framework-{version}-py3-none-any.whl"
    )

def _get_rows_task(row: PipelineRow, bundle: Bundle) -> Dict[str, Any]:
    """Task 1: Query UI metadata table and set task values."""
    region = bundle.variables.get("region", "eu")
    astellas_deployment_mode = bundle.variables.get(
        "astellas_deployment_mode", "production_mode"
    )
    return {
        "task_key": "get_rows_from_ui_table",
        "notebook_task": {
            "notebook_path": "/Workspace/Shared/astellas_engine_utilities/get_rows",
            "base_parameters": {
                "env": "${bundle.target}",
                "region": region,
                "pipeline_group": row.pipeline_group,
                "astellas_deployment_mode": astellas_deployment_mode,
            },
        },
    }

def _check_fivetran_task() -> Dict[str, Any]:
    """
    Task 2: Condition task — checks if get_rows found any fivetran_sync rows.

    Result:
        true  → fivetran_connection_ids is NOT empty → run fivetran sync first
        false → fivetran_connection_ids IS empty     → skip fivetran, go to ingestion
    """
    return {
        "task_key": "check_fivetran_needed",
        "depends_on": [{"task_key": "get_rows_from_ui_table"}],
        "condition_task": {
            "op": "NOT_EQUAL",
            "left": "{{tasks.get_rows_from_ui_table.values.fivetran_connection_ids}}",
            "right": "",
        },
    }

def _fivetran_sync_task(bundle: Bundle, cluster_key:str) -> Dict[str, Any]:
    """
    Task 3: Run fivetran sync — only when condition is true
    (fivetran_connection_ids is not empty).
    Skipped automatically when condition is false.
    """
    wheel_version = bundle.variables.get("ingestion_framework_wheel_version")
    wheel_path = _build_ingestion_framework_wheel_path_(
        wheel_version, bundle.target
    )
    return {
        "task_key": "run_fivetran_sync",
        "depends_on": [
            {"task_key": "check_fivetran_needed", "outcome": "true"},
        ],
        "job_cluster_key": cluster_key,
        "notebook_task": {
            "notebook_path": "/Workspace/Shared/astellas_engine_utilities/run_fivetran_sync",
            "base_parameters": {
                "connection_id": (
                    "{{tasks.get_rows_from_ui_table"
                    ".values.fivetran_connection_ids}}"
                ),
            },
        },
        "libraries": [
            {"whl": wheel_path},
        ],
    }

def _pipeline_task(
        pipeline_id_ref: str,
        pipeline_type: str,
        row: PipelineRow) -> Dict[str, Any]:
    """
    Task 4: Run ingestion pipeline — runs unless upstream failed.

    Depends on run_fivetran_sync with run_if: NONE_FAILED:
    - If fivetran ran and succeeded (condition=true): waits for completion, then runs
    - If fivetran was skipped (condition=false): still runs (skipped ≠ failed)
    - If fivetran ran and failed: does NOT run (protects against stale data)

    Flow:
        check_fivetran_needed
               │
          ┌────┴────┐
        TRUE      FALSE
          │         │
    run_fivetran    │ (skipped)
       _sync        │
          │         │
          └────┬────┘
               │
      run_ingestion_pipeline  ← RUNS (unless fivetran failed)
    """
    if pipeline_type == "ingestion":
        task_key = "run_ingestion_pipeline"
    else:
        task_key = "run_transformation_pipeline"

    if str(row.requires_fivetran).strip().lower() == "true" and pipeline_type == "ingestion":
        depends_on =  [
            {"task_key": "run_fivetran_sync"},
            {
                "task_key": "check_fivetran_needed",
                "outcome": "false",
            },
        ]
    elif str(row.requires_ingestion).strip().lower() == "true" and pipeline_type == "transformation":
        depends_on = [{"task_key": "run_ingestion_pipeline"}] 
    else:
        depends_on = [{"task_key": "get_rows_from_ui_table"}]

    return {
        "task_key": task_key,
        "depends_on": depends_on,
        "run_if": "NONE_FAILED",
        "pipeline_task": {
            "pipeline_id": pipeline_id_ref,
        },
    }

def _set_tags_task(row: PipelineRow, bundle: Bundle) -> Dict[str, Any]:
    """Task 5: Set tags — runs after ingestion pipeline completes."""
    region = bundle.variables.get("region", "eu")
    if str(row.requires_transformation).strip().lower() == "true":
        depends_on = [{"task_key": "run_transformation_pipeline"}]
    else:
        depends_on = [{"task_key": "run_ingestion_pipeline"}]
    
    tag_value = ""
    if str(row.requires_transformation).strip().lower() == "true" and  str(row.requires_ingestion).strip().lower() == "true":
        tag_value = "all"
    elif str(row.requires_transformation).strip().lower() == "true":
        tag_value = "transformation_framework"
    elif str(row.requires_ingestion).strip().lower() == "true":
        tag_value = "ingestion_framework"

    return {
        "task_key": "set_tags_for_pipeline_group",
        "depends_on": depends_on,
        "notebook_task": {
            "notebook_path": "/Workspace/Shared/astellas_engine_utilities/set_tags",
            "base_parameters": {
                "env": "${bundle.target}",
                "region": region,
                "pipeline_group": row.pipeline_group,
                "tag_value": tag_value,
            },
        },
    }

# ----------------------------
# Resource builders
# ----------------------------

def _job_resource_from_row(
    row: PipelineRow, bundle: Bundle, *, pipeline_keys: Dict[str, str]
) -> Dict[str, Any]:
    """
    Creates a job with conditional Fivetran sync:

    Flow:
        get_rows_from_ui_table
                 │
        check_fivetran_needed (condition: fivetran_connection_ids != "")
                 │
             ┌───┴───┐
          true      false
             │        │
       run_fivetran   │ (skipped)
          _sync       │
             │        │
             └───┬────┘
                 │
        run_ingestion_pipeline (always runs)
                 │
        set_tags_for_pipeline_group
    """

    # Include logic to add only required jobs:
    tasks = [_get_rows_task(row, bundle)]
    
    if str(row.requires_fivetran).strip().lower() == "true":
        tasks.append(_check_fivetran_task())
        tasks.append(_fivetran_sync_task(bundle, row.cluster_key))
    
    if str(row.requires_ingestion).strip().lower() == "true":
        pipeline_id_ref = f"${{resources.pipelines.{pipeline_keys.get('ingestion_pipeline_key')}.id}}"
        tasks.append(_pipeline_task(
            pipeline_id_ref,
            "ingestion",
            row))
    
    if str(row.requires_transformation).strip().lower() == "true":
        pipeline_id_ref = f"${{resources.pipelines.{pipeline_keys.get('transformation_pipeline_key')}.id}}"
        tasks.append(_pipeline_task(
            pipeline_id_ref,
            "transformation",
            row))
    
    tasks.append(_set_tags_task(row, bundle))

    cluster_policy_id = (
        (bundle.variables.get("cluster_policy_id") or "").strip() or None
    )


    job = {
        "name": f"{row.pipeline_group}_ingestion_job",
        "job_clusters": _build_job_clusters(
            policy_id=cluster_policy_id,
            cluster_key=row.cluster_key,
            region=bundle.variables.get("region") or ""),
        "tasks": tasks,
        "tags": _manage_tags_(row.pipeline_config, bundle=bundle),
    }

    _apply_schedule(job, row.trigger_type, row.cron_schedule,row.file_arrival_trigger_options)
    _apply_notifications(job, row.notifications_type, row.notifications_value)
    return job

def _assign_development_prefix(bundle: Bundle) -> str:
    """
    Creates a development prefix for the metadata table based on
    astellas_deployment_mode value
    """
    astellas_deployment_mode = bundle.variables.get(
        "astellas_deployment_mode", "production_mode"
    )
    return "_" + bundle.target if astellas_deployment_mode != "production_mode" else ""

def _ingestion_pipeline_resource_from_row(
    row: PipelineRow, bundle: Bundle
) -> Dict[str, Any]:
    """Create a pipeline object from each of the rows."""
    dlt_notebook_path = "/Workspace/Shared/astellas_engine_utilities/run_script"
    wheel_path = _build_ingestion_framework_wheel_path_(
        bundle.variables.get("ingestion_framework_wheel_version"),
        bundle.target,
    )
    catalog = bundle.variables.get("catalog")
    schema = bundle.variables.get("schema")
    dev_mode = _bundle_bool(bundle, "is_development_mode", default=True)

    schema_loc_base = (
        bundle.variables.get("schema_location_base") or ""
    ).strip()
    if not schema_loc_base:
        raise ValueError(
            "bundle variable 'schema_location_base' is required"
        )
    cluster_policy_id = (
        (bundle.variables.get("cluster_policy_id") or "").strip() or None
    )

    development_prefix = _assign_development_prefix(bundle=bundle)        

    metadata_table = (
        f"framework_operations_{bundle.target}"
        f".ingestion_framework.pipeline_operations_to_ingest{development_prefix}"
    )


    conf = {
        "ingestion.pipeline_group": row.pipeline_group,
        "ingestion.metadata_table": metadata_table
    }
    if row.secret_scope_s3:
        conf["ingestion.secret_scope_s3"] = row.secret_scope_s3

    conf = _merge_pipeline_config(conf, row.pipeline_config)

    pipeline: Dict[str, Any] = {
        "name": f"{row.pipeline_group}__ingestion_pipeline",
        "catalog": catalog,
        "schema": schema,
        "development": dev_mode,
        "continuous": False,
        "libraries": [{"notebook": {"path": dlt_notebook_path}}],
        "tags": _manage_tags_(conf, operation="ingestion", bundle=bundle),
        "configuration": conf,
        "environment": {"dependencies": [wheel_path]},
    }

    _apply_cluster(
        pipeline,
        row.cluster_key,
        policy_id=cluster_policy_id,
        region=bundle.variables.get("region") or "")
    return pipeline

def _transformation_pipeline_resource_from_row(
    row: PipelineRow, bundle: Bundle
) -> Dict[str, Any]:
    """
    Creates a DLT pipeline that runs src/run_transformations.

    The notebook reads these spark.conf keys at runtime:
      - transformation.pipeline_group
      - transformation.metadata_table
      - transformation.env
      - transformation.catalog
      - transformation.schema
    """
    dlt_notebook_path = "/Workspace/Shared/astellas_engine_utilities/run_transformations"
    wheel_path = _build_transformation_framework_wheel_path(bundle.variables.get("transformation_framework_wheel_version"), bundle.target)
    catalog = bundle.variables.get("catalog")
    schema = bundle.variables.get("schema")
    transformation_output_path = bundle.variables.get("output_generated_sql", "")
    env = bundle.target
    dev_mode = False
    cluster_policy_id = (
        (bundle.variables.get("cluster_policy_id") or "").strip() or None
    )

    development_prefix = _assign_development_prefix(bundle=bundle)        

    metadata_table = (
        f"framework_operations_{bundle.target}"
        f".ingestion_framework.pipeline_operations_to_ingest{development_prefix}"
    )

    # Configuration passed to notebook via spark.confgit
    conf = {
        "transformation.pipeline_group": row.pipeline_group,
        "transformation.metadata_table": metadata_table,
        "transformation.env": env,
        "transformation.catalog": catalog,
        "transformation.schema": schema,
        "transformation.output_sql_path": transformation_output_path,
    }

    # Merge extra config from TSV
    conf = _merge_pipeline_config(conf, row.pipeline_config)


    pipeline: Dict[str, Any] = {
        "name": f"{row.pipeline_group}__transformation_pipeline",
        "catalog": catalog,
        "schema": schema,
        "development": dev_mode,
        "continuous": False,
        "libraries": [{"notebook": {"path": dlt_notebook_path}}],
        "tags": _manage_tags_(conf, operation="transformation", bundle=bundle),
        "configuration": conf,
        "environment": {"dependencies": [wheel_path]},
    }
    

    _apply_cluster(pipeline, row.cluster_key, policy_id=cluster_policy_id)

    return pipeline


def _manage_tags_(conf: dict, operation: str = None, bundle: dict = {}) -> dict:

    base_tags = {
        "ingestion_framework_version": bundle.variables.get("ingestion_framework_wheel_version"),
        "transformation_framework_version": bundle.variables.get("transformation_framework_wheel_version"),
        "domain": bundle.variables.get("domain_tag", "missing_domain_tag"),
        "subdomain": bundle.variables.get("subdomain_tag", "missing_subdomain_tag"),
        "region": bundle.variables.get("region_tag", "missing_region_tag"),
        }

    if operation:
        base_tags.update(
           { "pipeline_operation": operation}
        )
    
    if "tags" in conf.keys():
        ad_hoc_tags = conf["tags"]
        # Clean configuration parameters if not at job level
        if not operation: 
            conf.pop("tags", conf)
        base_tags.update(ad_hoc_tags)

    return base_tags

# ----------------------------
# Main entry point
# ----------------------------


def load_resources(bundle: Bundle) -> Resources:
    resources = Resources()

    loader = PipelineConfigLoader(config_dir="config/")
    df = loader.load()
    rows = loader.to_rows(df)

    for r in rows:
        # 1) Create the pipeline resource
        # Check if we should create one or 2 pipeline resources:
        ingestion_pipeline_key = ""
        transformation_pipeline_key = ""
        job_key = ""
        if str(r.requires_ingestion).strip().lower() == "true":
            ingestion_pipeline_key = str("ig_") + (
                r.pipeline_group.replace("-", "_").replace(" ", "_").lower()
            )

            resources.add_pipeline(
                ingestion_pipeline_key, _ingestion_pipeline_resource_from_row(r, bundle)
            )

        if str(r.requires_transformation).strip().lower() == "true":
            transformation_pipeline_key = str("tr_") + (
                r.pipeline_group.replace("-", "_").replace(" ", "_").lower()
            )

            resources.add_pipeline(
                transformation_pipeline_key, _transformation_pipeline_resource_from_row(r, bundle)
            )

        if str(r.requires_transformation).strip().lower() == "true" and str(r.requires_ingestion).strip().lower() == "true":
            job_key = r.pipeline_group.replace("-", "_").replace(" ", "_").lower()
        elif ingestion_pipeline_key != "":
            job_key = ingestion_pipeline_key.replace("ig_", "") + str("_ingestion_job")
        else:
            job_key = transformation_pipeline_key.replace("tr_", "") + str("_transformation_job")

        # 2) Create the job that triggers that pipeline
        resources.add_job(
            job_key,
            _job_resource_from_row(r, bundle, pipeline_keys={
                "ingestion_pipeline_key": ingestion_pipeline_key,
                "transformation_pipeline_key": transformation_pipeline_key
                }),
        )

    return resources
