"""RetailFlow dbt orchestration DAG.

This DAG runs the RetailFlow dbt project with the isolated dbt virtual
environment baked into the Airflow image. It is intentionally manual-only:
``schedule=None`` and ``is_paused_upon_creation=True`` prevent any automatic
run until the DAG is unpaused or triggered explicitly.

The target schema is ``analytics_airflow`` so the pipeline never writes to the
development or production schemas used from the host machine.
"""

from __future__ import annotations

from datetime import timedelta

import pendulum
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

DBT_BIN = "/home/airflow/dbt-venv/bin/dbt"
DBT_PROJECT_DIR = "/opt/airflow/dbt/retailflow_analystics"
DBT_PROFILES_DIR = "/opt/airflow/dbt/profiles"

# Keep command construction in one place so every task uses the same project
# and profile, regardless of the process working directory.
DBT_ARGS = f"--project-dir {DBT_PROJECT_DIR} --profiles-dir {DBT_PROFILES_DIR}"


def dbt_task(task_id: str, command: str, *, timeout_minutes: int = 30) -> BashOperator:
    """Build a BashOperator that runs a dbt command with the Airflow profile."""
    return BashOperator(
        task_id=task_id,
        bash_command=f"{DBT_BIN} {command} {DBT_ARGS}",
        cwd=DBT_PROJECT_DIR,
        append_env=True,
        execution_timeout=timedelta(minutes=timeout_minutes),
    )


with DAG(
    dag_id="retailflow_dbt_pipeline",
    description="Validate, build and test the RetailFlow dbt project.",
    schedule=None,
    start_date=pendulum.datetime(2024, 1, 1, tz="UTC"),
    catchup=False,
    max_active_runs=1,
    is_paused_upon_creation=True,
    default_args={
        "owner": "retailflow-data-engineering",
        "retries": 2,
        "retry_delay": timedelta(minutes=5),
        "retry_exponential_backoff": True,
        "max_retry_delay": timedelta(minutes=30),
        "execution_timeout": timedelta(minutes=45),
    },
    tags=["retailflow", "dbt", "analytics"],
    doc_md=__doc__,
) as dag:
    validate_environment = BashOperator(
        task_id="validate_dbt_environment",
        bash_command=f"""
            set -euo pipefail
            test -x "{DBT_BIN}"
            test -f "{DBT_PROJECT_DIR}/dbt_project.yml"
            test -f "{DBT_PROFILES_DIR}/profiles.yml"
            "{DBT_BIN}" --version
            "{DBT_BIN}" debug {DBT_ARGS}
        """,
        cwd=DBT_PROJECT_DIR,
        append_env=True,
        execution_timeout=timedelta(minutes=5),
    )

    install_dependencies = dbt_task("dbt_deps", "deps", timeout_minutes=10)

    source_freshness = dbt_task(
        "dbt_source_freshness",
        "source freshness",
        timeout_minutes=10,
    )

    build_models = dbt_task("dbt_build", "build", timeout_minutes=45)

    test_models = dbt_task("dbt_test", "test", timeout_minutes=30)

    validate_environment >> install_dependencies >> source_freshness >> build_models >> test_models
