"""Dependency tests for the Airflow DAG without requiring Airflow locally."""

from __future__ import annotations

import runpy
import sys
import types
from pathlib import Path
from typing import Any


class FakeDAG:
    """Minimal DAG context manager that records constructor arguments."""

    instances: list["FakeDAG"] = []

    def __init__(self, **kwargs: Any) -> None:
        self.kwargs = kwargs
        self.tasks: list[FakeBashOperator] = []
        self.edges: set[tuple[str, str]] = set()
        FakeDAG.instances.append(self)

    def __enter__(self) -> "FakeDAG":
        FakeBashOperator.active_dag = self
        return self

    def __exit__(self, *_args: object) -> None:
        FakeBashOperator.active_dag = None


class FakeBashOperator:
    """Minimal operator that records task definitions and dependencies."""

    active_dag: FakeDAG | None = None

    def __init__(self, **kwargs: Any) -> None:
        self.task_id = kwargs["task_id"]
        self.kwargs = kwargs
        if self.active_dag is None:
            raise AssertionError("Task was defined outside the DAG context")
        self.dag = self.active_dag
        self.dag.tasks.append(self)

    def __rshift__(self, other: "FakeBashOperator") -> "FakeBashOperator":
        self.dag.edges.add((self.task_id, other.task_id))
        return other

    def __rrshift__(self, other: list["FakeBashOperator"]) -> "FakeBashOperator":
        for task in other:
            self.dag.edges.add((task.task_id, self.task_id))
        return self


def test_revenue_cycle_dag_tasks_and_order(monkeypatch: Any) -> None:
    """Ensure both ingestion branches finish before dbt models and tests."""
    FakeDAG.instances.clear()
    airflow_module = types.ModuleType("airflow")
    airflow_module.DAG = FakeDAG  # type: ignore[attr-defined]
    operators_module = types.ModuleType("airflow.operators")
    bash_module = types.ModuleType("airflow.operators.bash")
    bash_module.BashOperator = FakeBashOperator  # type: ignore[attr-defined]
    pendulum_module = types.ModuleType("pendulum")
    pendulum_module.datetime = lambda *args, **kwargs: (args, kwargs)  # type: ignore[attr-defined]
    monkeypatch.setitem(sys.modules, "airflow", airflow_module)
    monkeypatch.setitem(sys.modules, "airflow.operators", operators_module)
    monkeypatch.setitem(sys.modules, "airflow.operators.bash", bash_module)
    monkeypatch.setitem(sys.modules, "pendulum", pendulum_module)

    dag_path = (
        Path(__file__).resolve().parents[2]
        / "airflow"
        / "dags"
        / "healthcare_revenue_cycle_dag.py"
    )
    runpy.run_path(str(dag_path))

    assert len(FakeDAG.instances) == 1
    dag = FakeDAG.instances[0]
    assert dag.kwargs["dag_id"] == "healthcare_revenue_cycle"
    assert dag.kwargs["schedule"] is None
    assert dag.kwargs["catchup"] is False
    assert dag.kwargs["max_active_runs"] == 1
    assert dag.kwargs["default_args"]["retries"] == 2
    assert dag.kwargs["default_args"]["on_failure_callback"] is not None

    tasks = {task.task_id: task for task in dag.tasks}
    assert set(tasks) == {
        "validate_synthea_sources",
        "validate_cms_sources",
        "ingest_synthea",
        "ingest_cms",
        "run_dbt_models",
        "run_dbt_tests",
    }
    assert dag.edges == {
        ("validate_synthea_sources", "ingest_synthea"),
        ("validate_cms_sources", "ingest_cms"),
        ("ingest_synthea", "run_dbt_models"),
        ("ingest_cms", "run_dbt_models"),
        ("run_dbt_models", "run_dbt_tests"),
    }
    assert all(
        task.kwargs["bash_command"].startswith("set -euo pipefail;")
        for task in tasks.values()
    )
    assert tasks["run_dbt_models"].kwargs["do_xcom_push"] is False
    assert "dbt run" in tasks["run_dbt_models"].kwargs["bash_command"]
    assert "dbt test" in tasks["run_dbt_tests"].kwargs["bash_command"]
