"""Airflow orchestration for the healthcare revenue-cycle analytical pipeline."""

from __future__ import annotations

import logging
from datetime import timedelta
from pathlib import Path
from typing import Any

import pendulum
from airflow import DAG
from airflow.operators.bash import BashOperator

LOGGER = logging.getLogger(__name__)
PROJECT_ROOT = Path("/opt/airflow/project")


def log_task_failure(context: dict[str, Any]) -> None:
    """Record failure identifiers without logging environment secrets."""
    task_instance = context["task_instance"]
    LOGGER.error(
        "pipeline_task_failed dag_id=%s task_id=%s run_id=%s try_number=%s",
        task_instance.dag_id,
        task_instance.task_id,
        task_instance.run_id,
        task_instance.try_number,
    )


DEFAULT_ARGS = {
    "owner": "data-engineering",
    "depends_on_past": False,
    "email_on_failure": False,
    "email_on_retry": False,
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
    "retry_exponential_backoff": True,
    "max_retry_delay": timedelta(minutes=30),
    "execution_timeout": timedelta(hours=3),
    "on_failure_callback": log_task_failure,
}


def pipeline_task(task_id: str, command: str) -> BashOperator:
    """Create a fail-fast Bash task with consistent project context."""
    return BashOperator(
        task_id=task_id,
        bash_command=f"set -euo pipefail; {command}",
        cwd=str(PROJECT_ROOT),
        append_env=True,
        env={"PYTHONPATH": str(PROJECT_ROOT)},
        do_xcom_push=False,
    )


with DAG(
    dag_id="healthcare_revenue_cycle",
    description="Ingest validated sources, build dbt models, and run dbt tests.",
    default_args=DEFAULT_ARGS,
    start_date=pendulum.datetime(2026, 1, 1, tz="UTC"),
    schedule=None,
    catchup=False,
    max_active_runs=1,
    tags=["healthcare", "revenue-cycle", "dbt"],
) as dag:
    validate_synthea_sources = pipeline_task(
        "validate_synthea_sources",
        "python scripts/validate_source_files.py --directory data/raw/synthea",
    )
    validate_cms_sources = pipeline_task(
        "validate_cms_sources",
        "python scripts/download_cms_data.py --validate-only "
        "--output-directory data/raw/cms",
    )
    ingest_synthea = pipeline_task(
        "ingest_synthea",
        "python scripts/load_raw_data.py --source-directory data/raw/synthea",
    )
    ingest_cms = pipeline_task(
        "ingest_cms",
        "python scripts/load_cms_data.py --source-directory data/raw/cms",
    )
    run_dbt_models = pipeline_task(
        "run_dbt_models",
        "dbt run --project-dir dbt --profiles-dir dbt",
    )
    run_dbt_tests = pipeline_task(
        "run_dbt_tests",
        "dbt test --project-dir dbt --profiles-dir dbt",
    )

    validate_synthea_sources >> ingest_synthea
    validate_cms_sources >> ingest_cms
    [ingest_synthea, ingest_cms] >> run_dbt_models >> run_dbt_tests
