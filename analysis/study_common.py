"""Study reduction and paired statistics; no imputation of missing/incorrect trials."""
import json
from pathlib import Path

import numpy as np
import pandas as pd
from scipy import stats


def detail(row):
    value = row.get("detail", "")
    return json.loads(value) if isinstance(value, str) and value.startswith("{") else {}


def paired_summary(values):
    a = np.asarray(values, dtype=float)
    a = a[np.isfinite(a)]
    n = len(a)
    if n < 2:
        return dict(n=n, mean=float(a.mean()) if n else None, ci95=None, dz=None,
                    t_stat=None, t_p=None, wilcoxon_p=None)
    mean, sd = float(a.mean()), float(a.std(ddof=1))
    half = float(stats.t.ppf(.975, n-1) * sd/np.sqrt(n))
    return dict(n=n, mean=mean, ci95=[mean-half, mean+half], dz=mean/sd if sd else None,
                t_stat=float(mean/(sd/np.sqrt(n))) if sd else None,
                t_p=float(stats.ttest_1samp(a, 0).pvalue) if sd else (1. if mean == 0 else 0.),
                wilcoxon_p=float(stats.wilcoxon(a).pvalue) if np.any(a != 0) else 1.)


def mode_summary(events, duration):
    state = str(events.iloc[0].layout_mode)
    previous, nonfull, changes = 0., 0., 0
    for _, row in events[events.event.eq("mode_change")].iterrows():
        time = min(duration, max(previous, float(row.t_rel_ms)))
        if state != "full":
            nonfull += time - previous
        previous, state = time, detail(row).get("mode", row.layout_mode)
        changes += 1
    if state != "full":
        nonfull += duration - previous
    return changes, nonfull/duration if duration > 0 else 0.


def reduce_sessions(paths, include_pilots=False):
    trials, tlx, exclusions, preferences = [], [], [], []
    for path in paths:
        f = pd.read_csv(path, comment="#", keep_default_na=False)
        start = f[f.event.eq("study_start")]
        if len(start) != 1:
            raise ValueError(f"Expected exactly one study_start in {path}")
        pilot = bool(detail(start.iloc[0]).get("pilot", False))
        if pilot and not include_pilots:
            exclusions.append(dict(file=str(path), reason="PILOT")); continue
        if f.event.eq("study_abort").any() or not f.event.eq("study_end").any():
            exclusions.append(dict(file=str(path), reason="aborted/incomplete session")); continue
        for _, row in f[f.event.eq("preference_submitted")].iterrows():
            preferences.append(dict(participant_id=row.participant_id, **detail(row)))
        for index, group in f.groupby("condition_index", sort=False):
            starts, ends = group[group.event.eq("task_start")], group[group.event.eq("task_end")]
            if len(starts) != 1 or len(ends) != 1:
                exclusions.append(dict(file=str(path), condition_index=str(index), reason="missing/duplicate trial boundary")); continue
            first, last = starts.iloc[0], ends.iloc[0]
            # Row order, not wall-clock subtraction, selects events in the trial.
            task = group.loc[starts.index[0]:ends.index[0]]
            if task.t_rel_ms.astype(float).diff().dropna().lt(0).any():
                raise ValueError(f"Nonmonotonic task clock in {path}, condition {index}")
            result, begin = detail(last), detail(first)
            duration = float(result["duration_ms"])
            if duration <= 0:
                raise ValueError("Nonpositive duration")
            changes, share = mode_summary(task, duration)
            taps = task[task.event.isin(["hit", "miss", "drag"])].copy()
            taps = taps[taps.apply(lambda row: "pointer" in detail(row), axis=1)]
            counts = taps.event.value_counts()
            tap_count = int(counts.get("hit", 0) + counts.get("miss", 0))
            trials.append(dict(file=Path(path).name, participant_id=int(first.participant_id),
                condition_index=int(index), interface=first.interface, context=first.context,
                task_set=int(first.task_set), target=begin.get("target"), pilot=pilot,
                correct=bool(result["correct"]), completion_s=duration/1000,
                hits=int(counts.get("hit", 0)), misses=int(counts.get("miss", 0)),
                drags=int(counts.get("drag", 0)), taps= tap_count,
                misses_per_tap=float(counts.get("miss", 0)/tap_count) if tap_count else None,
                mode_changes=changes, non_full_share=share,
                instruction_views=int(task.event.eq("instruction_viewed").sum()),
                interruptions=int(task.event.eq("app_pause").sum())))
            for _, row in group[group.event.eq("tlx_submitted")].iterrows():
                tlx.append(dict(participant_id=int(row.participant_id), interface=row.interface,
                                context=row.context, task_set=int(row.task_set), **detail(row)))
    trials = pd.DataFrame(trials)
    if not trials.empty and trials.duplicated(["participant_id", "interface", "context"]).any():
        raise ValueError("Duplicate participant/condition: choose one pre-specified session, do not pool repeats")
    return trials, pd.DataFrame(tlx), exclusions, preferences


def contrasts(trials):
    correct = trials[trials.correct & trials.interruptions.eq(0)].copy()
    correct["log_s"] = np.log(correct.completion_s)
    pivot = correct.pivot(index="participant_id", columns=["interface", "context"], values="log_s")
    required = [(i, c) for i in ["Static", "Adaptive"] for c in ["Seated", "Walking"]]
    pivot = pivot.reindex(columns=pd.MultiIndex.from_tuples(required))
    complete = pivot.dropna()
    walking = (pivot[("Adaptive", "Walking")]-pivot[("Static", "Walking")]).dropna()
    seated = (pivot[("Adaptive", "Seated")]-pivot[("Static", "Seated")]).dropna()
    manipulation = (pivot[("Static", "Walking")]-pivot[("Static", "Seated")]).dropna()
    interaction = ((complete[("Adaptive", "Walking")]-complete[("Static", "Walking")])-
                   (complete[("Adaptive", "Seated")]-complete[("Static", "Seated")]))
    seated_upper = (float(seated.mean()+stats.t.ppf(.95, len(seated)-1)*seated.std(ddof=1)/np.sqrt(len(seated)))
                    if len(seated)>1 else None)
    raw = correct.pivot(index="participant_id", columns=["interface", "context"], values="completion_s")
    raw = raw.reindex(columns=pd.MultiIndex.from_tuples(required))
    return dict(primary_interaction_log_time=paired_summary(interaction),
                walking_adaptive_minus_static_log=paired_summary(walking),
                seated_adaptive_minus_static_log=paired_summary(seated),
                seated_one_sided_95_upper_log_ratio=seated_upper,
                manipulation_walking_minus_seated_static_log=paired_summary(manipulation),
                walking_adaptive_minus_static_seconds=paired_summary(raw[("Adaptive", "Walking")]-raw[("Static", "Walking")]),
                seated_adaptive_minus_static_seconds=paired_summary(raw[("Adaptive", "Seated")]-raw[("Static", "Seated")]),
                complete_correct_participants=list(map(int, complete.index)),
                primary_definition="(log AdaptiveWalking - log StaticWalking) - (log AdaptiveSeated - log StaticSeated)",
                direction="Negative primary contrast favours adaptation more when walking",
                ci="two-sided paired t 95% confidence intervals; Wilcoxon is a robustness check")
