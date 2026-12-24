"""Compare annotations to finalized logger events; annotations are independent ground truth."""
import argparse
import json
from pathlib import Path

import pandas as pd
from output import write_csv
from sklearn.metrics import cohen_kappa_score, confusion_matrix


def compare(annotation_path, event_path):
    annotated = pd.read_csv(annotation_path, comment="#")
    events = pd.read_csv(event_path, comment="#")
    events = events[events.event.isin(["hit", "miss", "drag"])].copy()
    events["parsed"] = events.detail.map(lambda s: json.loads(s) if pd.notna(s) else {})
    events = events[events.parsed.map(lambda d: "pointer" in d)].copy()
    events["pointer"] = events.parsed.map(lambda d: d["pointer"])
    keys = ["participant_id", "condition_index", "pointer"]
    classes = ["hit", "miss", "drag"]
    if not set(annotated.classification).issubset(classes):
        raise ValueError("Annotations must use hit, miss or drag")
    joined = annotated.merge(events[keys + ["event"]], on=keys, how="left", validate="one_to_one")
    matched = joined.dropna(subset=["event"])
    table = confusion_matrix(matched.classification, matched.event, labels=classes)
    agreement = float(matched.classification.eq(matched.event).mean()) if len(matched) else None
    return dict(annotated=len(annotated), matched=len(matched),
                missing_logger_events=len(joined) - len(matched), agreement=agreement,
                kappa=float(cohen_kappa_score(matched.classification, matched.event, labels=classes))
                if len(set(matched.classification) | set(matched.event)) > 1 else None,
                classes=classes, confusion_matrix=table.tolist()), joined


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--annotations", required=True, type=Path)
    p.add_argument("--events", required=True, type=Path)
    p.add_argument("--out", required=True, type=Path)
    a = p.parse_args()
    report, joined = compare(a.annotations, a.events)
    synthetic = any("SIMULATED" in p.name.upper() or "SYNTHETIC" in p.name.upper()
                    for p in [a.annotations, a.events])
    report["data_kind"] = "SIMULATED" if synthetic else "REAL_UNVALIDATED"
    a.out.mkdir(parents=True, exist_ok=True)
    prefix = "SIMULATED_" if synthetic else ""
    (a.out / f"{prefix}tap_agreement.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    write_csv(joined, a.out / f"{prefix}tap_matches.csv", index=False)
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
