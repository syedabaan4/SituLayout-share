"""Offline preregistered 2x2 summaries; PILOT sessions excluded by default."""
import argparse
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

from study_common import contrasts, reduce_sessions
from output import write_csv


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--data", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--include-pilots", action="store_true")
    p.add_argument("--seated-margin", type=float, help="Preregistered allowable seated slowdown fraction, e.g. 0.10")
    a = p.parse_args()
    if a.seated_margin is not None and a.seated_margin <= 0:
        raise ValueError("Noninferiority margin must be positive and preregistered")
    files = sorted(a.data.glob("*study_P*.csv"))
    if not files:
        raise ValueError("No study_P*.csv files")
    synthetic = ["SIMULATED" in x.name.upper() or "SYNTHETIC" in x.name.upper() or
                 "SIMULATED" in x.read_text(encoding="utf-8").splitlines()[0] for x in files]
    if any(synthetic) and not all(synthetic):
        raise ValueError("Refusing to combine real and simulated sessions")
    prefix = "SIMULATED_" if all(synthetic) else ""
    a.out.mkdir(parents=True, exist_ok=True)
    trials, tlx, exclusions, preferences = reduce_sessions(files, a.include_pilots)
    report = dict(data_kind="SIMULATED" if prefix else "REAL_UNVALIDATED",
                  exclusions=exclusions, preferences=preferences,
                  tlx_polarity="1-7 raw; higher overall_performance=better; other five higher=worse",
                  gates="pending data" if prefix else "Requires preregistered human review")
    if not trials.empty:
        write_csv(trials, a.out / f"{prefix}trials.csv", index=False)
        write_csv(trials[~trials.correct], a.out / f"{prefix}incorrect_trials.csv", index=False)
        write_csv(tlx, a.out / f"{prefix}raw_TLX.csv", index=False)
        report.update(contrasts(trials))
        if a.seated_margin is not None:
            import math
            upper = report["seated_one_sided_95_upper_log_ratio"]
            report["seated_noninferiority"] = dict(preregistered_margin=a.seated_margin,
                upper_ratio=math.exp(upper) if upper is not None else None,
                upper_below_margin=upper < math.log1p(a.seated_margin) if upper is not None else None,
                note="Interpret only under a completed preregistration; simulated data is not evidence")
        summary = trials.groupby(["interface", "context"]).agg(
            trials=("correct", "size"), error_rate=("correct", lambda s: 1-s.mean()),
            misses_per_tap=("misses_per_tap", "mean"), mode_changes=("mode_changes", "mean"),
            non_full_share=("non_full_share", "mean"))
        summary["correct_mean_time_s"] = trials[trials.correct & trials.interruptions.eq(0)].groupby(
            ["interface", "context"]).completion_s.mean()
        write_csv(summary, a.out / f"{prefix}condition_summary.csv")
        write_csv(trials[trials.correct & trials.interruptions.eq(0)].groupby("task_set").completion_s.agg(["count", "mean", "std"]),
            a.out / f"{prefix}pilot_set_difficulty.csv")
        fig, ax = plt.subplots(figsize=(7, 4))
        for interface, group in trials[trials.correct & trials.interruptions.eq(0)].groupby("interface"):
            means = group.groupby("context").completion_s.mean().reindex(["Seated", "Walking"])
            ax.plot(means.index, means.values, "o-", label=interface)
        ax.set(ylabel="Correct completion time (s)", title=f"{prefix}Interface × Context")
        ax.legend(); fig.tight_layout(); fig.savefig(a.out / f"{prefix}interaction.png", dpi=180); plt.close(fig)
        fig, ax = plt.subplots(figsize=(7, 4))
        trials[trials.correct & trials.interruptions.eq(0)].boxplot(column="completion_s", by="task_set", ax=ax)
        ax.set(title=f"{prefix}Set difficulty (descriptive)", ylabel="Correct time (s)")
        fig.suptitle(""); fig.tight_layout(); fig.savefig(a.out / f"{prefix}sets.png", dpi=180); plt.close(fig)
    output = a.out / f"{prefix}study_report.json"
    output.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8")
    print(output.read_text(encoding="utf-8"))


if __name__ == "__main__":
    try:
        main()
    except ValueError as exc:
        raise SystemExit(f"REFUSED: {exc}") from exc
