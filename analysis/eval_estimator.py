"""Tune on tuning/; evaluate once on disjoint held_out/ people. No human data shipped."""
import argparse
import json
from pathlib import Path

import numpy as np
import pandas as pd
from output import write_csv

from estimator_common import (DEFAULTS, GRID, LABELS, digest, fit, leakage_check,
                              load_recordings, metrics, predict, recording_version, settings_hash, temporal_report)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=["tune", "evaluate"])
    p.add_argument("--data", type=Path, required=True)
    p.add_argument("--thresholds", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    args = p.parse_args()
    f, paths = load_recordings(args.data)
    args.out.mkdir(parents=True, exist_ok=True)
    prefix = "SYNTHETIC_" if f.synthetic.any() else ""
    report = {"data_kind": "SYNTHETIC" if prefix else "REAL_UNVALIDATED", "gate_status": "pending data"}
    report['motion_algorithm'] = recording_version(f)
    if args.action == "tune":
        if args.thresholds.exists():
            raise ValueError("Refusing to overwrite fitted thresholds; choose a new filename")
        cfg = fit(f)
        provenance = dict(thresholds=cfg, motion_algorithm=recording_version(f), tuning_root=str(args.data.resolve()),
                          extraction_settings=f.attrs.get('extraction_settings'),
                          training_sha256=[digest(x) for x in paths],
                          training_participants=sorted(set(f.participant_id.astype(str))),
                          settings_sha256=settings_hash(cfg), data_kind=report["data_kind"])
        args.thresholds.parent.mkdir(parents=True, exist_ok=True)
        args.thresholds.write_text(json.dumps(provenance, indent=2), encoding="utf-8")
        sweep = []
        # One-factor ROC tables hold all other fitted thresholds constant.
        for key, grid in GRID.items():
            for value in sorted(set([*grid, 0, 10])):
                candidate = {**cfg, key: value}
                pred = predict(f, candidate)
                target = "still" if key == "stillStdMax" else "walking"
                truth = f.truth.eq(target)
                positive = pred == target
                sweep.append(dict(threshold=key, value=value, target=target,
                                  tpr=float(positive[truth].mean()) if truth.any() else None,
                                  fpr=float(positive[~truth].mean()) if (~truth).any() else None,
                                  **metrics(f, candidate)))
        write_csv(pd.DataFrame(sweep), args.out / f"{prefix}threshold_sweep_ROC.csv", index=False)
        folds = []
        for person in sorted(f.participant_id.unique()):
            train, test = f[f.participant_id != person], f[f.participant_id == person]
            if train.empty:
                continue
            fold_cfg = fit(train)
            folds.append(dict(held_participant=str(person), thresholds=fold_cfg, **metrics(test, fold_cfg)))
        report["LOPO_tuning_only"] = folds
    else:
        fitted = json.loads(args.thresholds.read_text(encoding="utf-8"))
        if fitted.get('motion_algorithm', 'legacy-v1') != recording_version(f):
            raise ValueError('Motion algorithm mismatch between tuning and held-out recordings')
        if fitted.get('extraction_settings') != f.attrs.get('extraction_settings'):
            raise ValueError('Extraction settings differ between tuning and held-out recordings')
        if any(fitted['thresholds'][key] != value for key, value in f.attrs.get('fixed_motion_settings', {}).items()):
            raise ValueError('Unswept rhythm settings differ from fitted thresholds')
        leakage_check(args.data, f, paths, fitted)
        if fitted.get("data_kind") != report["data_kind"]:
            raise ValueError("Synthetic/real provenance mismatch")
        cfg = fitted["thresholds"]
    report.update(metrics(f, cfg))
    report["thresholds"] = cfg
    report["temporal"] = temporal_report(f)
    report["people"] = int(f.participant_id.nunique())
    report["hold_styles"] = int(f.hold_style.nunique())
    seated = f[f.truth.eq("still")]
    walk = f[f.truth.eq("walking") & ((f.t_ms - f.label_onset_ms) >= 6000)]
    report["seated_non_full_seconds"] = int(seated.applied_mode.ne("full").sum())
    report["seated_seconds"] = len(seated)
    # Predict the entire trace first; filtering away onset frames loses confirmation history.
    full_pred = pd.Series(predict(f, cfg), index=f.index)
    report["walking_recall_after_6_s"] = float(np.mean(full_pred.loc[walk.index] == "walking")) if len(walk) else None
    report["gates"] = {key: "pending data" for key in [
        "3_people_2_holds", "600_seated_seconds_zero_false_adaptation", "walking_recall_90_percent",
        "median_onset_5_s", "median_exit_6_s", "steady_walking_flicker_1_per_min"]}
    report["gate_note"] = ("Proposed gates require instructor confirmation, typing/gesture coverage, "
                           "recording-config audit and human review; inspect reported metrics and censoring.")
    write_csv(pd.DataFrame(report["confusion_matrix"], index=LABELS, columns=LABELS), 
        args.out / f"{prefix}confusion.csv")
    per_second = f.copy()
    per_second["predicted"] = predict(f, cfg)
    per_second["correct"] = per_second.predicted.eq(per_second.truth)
    write_csv(per_second, args.out / f"{prefix}per_second.csv", index=False)
    output = args.out / f"{prefix}{args.action}_report.json"
    output.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8")
    print(output.read_text(encoding="utf-8"))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError) as exc:
        raise SystemExit(f"REFUSED: {exc}") from exc
