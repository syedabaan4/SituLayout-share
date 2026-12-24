"""Mechanical log sanity checks. Independent observation is still needed for validity."""
import argparse
import csv
import json
from pathlib import Path

import pandas as pd
from simulate_session import EVENTS, SENSORS


def read_checked(path, columns):
    with Path(path).open(encoding="utf-8-sig", newline="") as stream:
        first = stream.readline()
        if not first.startswith("#"):
            stream.seek(0)
        rows = list(csv.reader(stream))
    if not rows or rows[0] != columns:
        raise ValueError(f"Unexpected header in {path}")
    if any(len(row) != len(columns) for row in rows[1:]):
        raise ValueError(f"CSV column count mismatch in {path}")
    return pd.DataFrame(rows[1:], columns=columns)


def audit(events_path, sensors_path):
    events, sensors = read_checked(events_path, EVENTS), read_checked(sensors_path, SENSORS)
    issues, tasks = [], []
    for index, group in events.groupby("condition_index", sort=False):
        start, end = group[group.event.eq("task_start")], group[group.event.eq("task_end")]
        if len(start) != 1 or len(end) != 1:
            issues.append(f"Condition {index}: expected one Start/Done pair"); continue
        task = group.loc[start.index[0]:end.index[0]]
        if task.t_rel_ms.astype(int).diff().dropna().lt(0).any():
            issues.append(f"Condition {index}: nonmonotonic relative clock")
        duration = json.loads(end.iloc[0].detail)["duration_ms"]
        if abs(int(end.iloc[0].t_rel_ms)-duration) > 1:
            issues.append(f"Condition {index}: duration differs from task-end clock")
        if task.task_set.nunique() != 1 or not task.task_set.iloc[0]:
            issues.append(f"Condition {index}: inconsistent/missing task set")
        submissions = group[group.event.eq("tlx_submitted")]
        if len(submissions) != 1 or len(json.loads(submissions.iloc[0].detail)) != 6:
            issues.append(f"Condition {index}: expected six TLX responses")
        observed = task[task.event.str.startswith("milestone_")].event.to_list()
        expected = ["milestone_item_added", "milestone_qty_3", "milestone_note_set"]
        if observed != expected[:len(observed)]:
            issues.append(f"Condition {index}: milestone order invalid")
        first, last = int(start.iloc[0].ts_ms), int(end.iloc[0].ts_ms)
        sensor = sensors[sensors.condition_index.eq(index) & sensors.ts_ms.astype(int).between(first,last)]
        if sensor.empty:
            issues.append(f"Condition {index}: no in-task sensor rows")
        elif task.iloc[0].interface == "Static" and sensor.applied_mode.ne("full").any():
            issues.append(f"Condition {index}: Static applied a non-Full mode")
        if not sensor.empty and sensor.task_set.nunique() != 1:
            issues.append(f"Condition {index}: inconsistent sensor task set")
        tasks.append(dict(condition_index=index, duration_ms=duration, event_rows=len(task),
                          sensor_rows=len(sensor), interruptions=int(task.event.eq("app_pause").sum())))
    if len(tasks) != 4:
        issues.append("Expected four completed conditions")
    return dict(data_kind="SIMULATED" if "SIMULATED" in str(events_path) else "REAL_UNVALIDATED",
                mechanical_checks_passed=not issues, issues=issues, tasks=tasks,
                note="Software consistency only; comprehension, tap agreement and manipulation still need observation")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--events", required=True, type=Path)
    p.add_argument("--sensors", required=True, type=Path)
    p.add_argument("--out", required=True, type=Path)
    a = p.parse_args()
    result = audit(a.events, a.sensors)
    a.out.mkdir(parents=True, exist_ok=True)
    prefix = "SIMULATED_" if result["data_kind"] == "SIMULATED" else ""
    (a.out/f"{prefix}session_audit.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(json.dumps(result, indent=2))
    raise SystemExit(0 if result["mechanical_checks_passed"] else 1)
