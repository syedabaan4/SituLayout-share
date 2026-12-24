"""Offline per-second classifier, matching Dart's ordered threshold rules."""
import hashlib
import itertools
import json
from pathlib import Path

import numpy as np
import pandas as pd
from sklearn.metrics import confusion_matrix

LABELS = ["still", "walking", "running", "other"]
LEGACY_DEFAULTS = dict(stillStdMax=.15, walkStdMin=.6, walkCadenceMin=1.,
                walkCadenceMax=2.8, runStdMin=3., runCadenceMin=2.8)
MOTION_VERSION = 'rhythm-v2'
DEFAULTS = dict(**LEGACY_DEFAULTS, walkMinPeaks=4, walkIntervalCvMax=.3,
                walkPeakSpanMin=.6, walkPeakAgePeriodsMax=1.75,
                walkConfirmWindows=2, hopSec=1.)
RHYTHM_COLUMNS = {'peaks', 'interval_cv', 'peak_span', 'peak_age_periods',
                  'last_peak_ms', 't_ms', 'recording'}
GRID = dict(stillStdMax=[.08, .15, .25, .4], walkStdMin=[.4, .6, .8, 1.2],
            walkCadenceMin=[.7, 1., 1.3], walkCadenceMax=[2.4, 2.8, 3.])
FIXED_KEYS = set(DEFAULTS) - set(GRID)
EXTRACTION_KEYS = {'sensorPeriodMs', 'windowSec', 'peakMin', 'peakMinSpacingMs'}


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def settings_hash(settings):
    return hashlib.sha256(json.dumps(settings, sort_keys=True).encode()).hexdigest()


def recording_version(f):
    versions = set(f.motion_algorithm) if 'motion_algorithm' in f else {'legacy-v1'}
    if len(versions) != 1 or not versions.issubset({'legacy-v1', MOTION_VERSION}):
        raise ValueError('Do not mix motion algorithm versions; evaluate each version separately')
    return versions.pop()


def load_recordings(folder):
    paths = sorted(Path(folder).resolve().glob("**/*_features.csv"))
    if not paths:
        raise ValueError("No *_features.csv recordings found")
    frames, fixed_configs, extraction_configs = [], [], []
    for path in paths:
        f = pd.read_csv(path, comment="#")
        required = {"participant_id", "hold_style", "label", "label_onset_ms", "t_ms",
                    "std", "cadence", "valid", "applied_mode"}
        if not required.issubset(f.columns):
            raise ValueError(f"Missing columns in {path}: {required - set(f.columns)}")
        if f.empty or f.t_ms.duplicated().any() or not f.t_ms.is_monotonic_increasing:
            raise ValueError(f"Empty, duplicate or nonmonotonic timestamps: {path}")
        f["truth"] = f.label.replace({"still_seated": "still", "walking_hand": "walking"})
        if not set(f.truth).issubset(LABELS):
            raise ValueError(f"Unknown ground-truth label in {path}")
        f["valid"] = f.valid.astype(str).str.lower().eq("true")
        f["recording"] = str(path)
        f["synthetic"] = ("SYNTHETIC" in str(path).upper() or
                          "SYNTHETIC" in path.read_text(encoding="utf-8").splitlines()[0].upper())
        if recording_version(f) == MOTION_VERSION:
            meta_path = path.with_name(path.name.replace('_features.csv', '_metadata.json'))
            if not meta_path.exists():
                raise ValueError(f'rhythm-v2 requires recording metadata: {meta_path}')
            meta = json.loads(meta_path.read_text(encoding='utf-8'))
            if meta.get('motion_algorithm') != MOTION_VERSION or meta.get('interrupted', True):
                raise ValueError('Use complete rhythm-v2 recordings with matching metadata')
            cfg = meta['cfg']
            fixed_configs.append({key: cfg[key] for key in FIXED_KEYS})
            extraction_configs.append({key: cfg[key] for key in EXTRACTION_KEYS})
        frames.append(f)
    combined = pd.concat(frames, ignore_index=True)
    recording_version(combined)
    if fixed_configs:
        if any(c != fixed_configs[0] for c in fixed_configs) or any(c != extraction_configs[0] for c in extraction_configs):
            raise ValueError('Freeze extraction and unswept rhythm settings across recordings')
        combined.attrs['fixed_motion_settings'] = fixed_configs[0]
        combined.attrs['extraction_settings'] = extraction_configs[0]
    return combined, paths


def predict(f, cfg):
    rhythm = 'walkConfirmWindows' in cfg
    if recording_version(f) == MOTION_VERSION and not rhythm:
        raise ValueError('New recordings require rhythm-v2 thresholds')
    if rhythm and not RHYTHM_COLUMNS.issubset(f.columns):
        raise ValueError('rhythm-v2 needs rhythm diagnostics; legacy recordings cannot validate it')
    still = (f["std"] < cfg["stillStdMax"]) & f.valid
    run = (f["std"] >= cfg["runStdMin"]) & (f.cadence > cfg["runCadenceMin"]) & f.valid
    walk = ((f["std"] >= cfg["walkStdMin"]) & f.cadence.between(
        cfg["walkCadenceMin"], cfg["walkCadenceMax"]) & f.valid)
    if rhythm:
        walk &= ((f.peaks >= cfg['walkMinPeaks']) &
                 (f.interval_cv <= cfg['walkIntervalCvMax']) &
                 (f.peak_span >= cfg['walkPeakSpanMin']) &
                 (f.peak_age_periods <= cfg['walkPeakAgePeriodsMax']))
    predicted = np.select([still, run, walk], ['still', 'running', 'walking'], default='other')
    if rhythm:
        # Preserve per-recording history across label changes, as in the live app.
        states = {}
        for pos, row in enumerate(f.itertuples(index=False)):
            last_tick, last_peak, count = states.get(row.recording, (None, None, 0))
            if last_tick is None or row.t_ms - last_tick >= cfg['hopSec'] * 1000:
                continuous = last_tick is not None and row.t_ms - last_tick <= cfg['hopSec'] * 1500
                fresh = pd.notna(row.last_peak_ms) and (last_peak is None or row.last_peak_ms > last_peak)
                count = (count + 1 if continuous else 1) if predicted[pos] == 'walking' and fresh else 0
                states[row.recording] = (row.t_ms, row.last_peak_ms if pd.notna(row.last_peak_ms) else None, count)
            if predicted[pos] == 'walking' and count < cfg['walkConfirmWindows']:
                predicted[pos] = 'other'
    return predicted


def metrics(f, cfg):
    predicted = predict(f, cfg)
    cm = confusion_matrix(f.truth, predicted, labels=LABELS)
    present = cm.sum(axis=1) > 0
    recall = np.divide(cm.diagonal(), cm.sum(axis=1), out=np.zeros(4), where=present)
    return dict(accuracy=float(np.mean(predicted == f.truth)),
                balanced_accuracy=float(recall[present].mean()),
                confusion_matrix=cm.tolist(), labels=LABELS,
                invalid_seconds=int((~f.valid).sum()), seconds=len(f))


def candidates(version=MOTION_VERSION, fixed=None):
    for values in itertools.product(*GRID.values()):
        yield {**(DEFAULTS if version == MOTION_VERSION else LEGACY_DEFAULTS), **(fixed or {}), **dict(zip(GRID, values))}


def fit(f):
    # Objective fixed before held-out evaluation. Tie-break uses first grid entry.
    scored = [(metrics(f, c)["balanced_accuracy"], c) for c in candidates(recording_version(f), f.attrs.get('fixed_motion_settings'))]
    return max(scored, key=lambda x: x[0])[1]


def leakage_check(folder, f, paths, fitted):
    root = Path(folder).resolve()
    tuned = Path(fitted["tuning_root"]).resolve()
    if root == tuned or root in tuned.parents or tuned in root.parents:
        raise ValueError("Tuning and held-out folders must be separate, non-nested folders")
    if settings_hash(fitted["thresholds"]) != fitted["settings_sha256"]:
        raise ValueError("Threshold file changed after fitting; fit a fresh provenance file")
    if set(map(digest, paths)) & set(fitted["training_sha256"]):
        raise ValueError("Held-out recordings were used to fit these thresholds (content hash)")
    if set(f.participant_id.astype(str)) & set(fitted["training_participants"]):
        raise ValueError("Participant overlap: use held-out people, not a renamed recording")


def temporal_report(f):
    """Recorded applied modes, never recomputed modes masquerading as live latency."""
    onset, exit_, flicker, transitions = [], [], [], []
    for name, recording in f.groupby("recording"):
        for onset_ms, segment in recording.groupby("label_onset_ms", sort=False):
            label = segment.truth.iloc[0]
            desired = segment.applied_mode.ne("full") if label in ("walking", "running") else segment.applied_mode.eq("full")
            latency = float((segment.loc[desired, "t_ms"].iloc[0] - onset_ms) / 1000) if desired.any() else None
            transitions.append(dict(recording=name, label=label, onset_ms=int(onset_ms), latency_s=latency))
            # Never drop undetected segments from denominators; report censoring explicitly.
            if label in ("walking", "running"):
                onset.append(latency)
            elif onset_ms > 0 and label == "still":
                exit_.append(latency)
            steady = segment[segment.t_ms - onset_ms >= 6000]
            if label == "walking" and len(steady) > 1:
                changes = int(steady.applied_mode.ne(steady.applied_mode.shift()).sum() - 1)
                minutes = (steady.t_ms.iloc[-1] - steady.t_ms.iloc[0]) / 60000
                flicker.append(changes / minutes if minutes > 0 else 0)
    def median(values):
        finite = [x for x in values if x is not None]
        return float(np.median(finite)) if finite else None
    return dict(recorded_median_onset_s=median(onset), recorded_median_exit_s=median(exit_),
                onset_censored=sum(v is None for v in onset), exit_censored=sum(v is None for v in exit_),
                steady_walking_changes_per_min=flicker, segments=transitions,
                warning="Latencies use recorded applied modes and recording-time config; classifier scores use fitted thresholds.")
