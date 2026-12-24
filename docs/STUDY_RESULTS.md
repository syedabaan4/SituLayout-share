# SituLayout main study results (real data, 8 November 2026)

All sessions were run by one researcher on one phone.

Data kind: REAL_UNVALIDATED (real participants; detector thresholds not calibrated).
Raw exports: `analysis/data/study/` (gitignored; originals kept in the export folder).
Generated outputs: `docs/study_results/` (copy of `analysis/data/study_report/`).
Command: `.venv/Scripts/python analysis/analyze_study.py --data analysis/data/study --out analysis/data/study_report --seated-margin 0.10`

## Sample and data quality

- Pilot ID 1001 (PILOT on): completed, excluded from analysis automatically.
- Main IDs 1–12: all 12 completed, none aborted (three full Latin-square cycles,
  as preregistered). 48 trials.
- `audit_session.py` mechanical checks passed for all 13 sessions; no interruptions
  or app pauses logged.
- One incorrect trial: P4, Static-Seated (set 2). It is excluded from time
  analyses, so the primary interaction and seated contrasts use n = 11 and the
  walking contrast uses n = 12.
- Device note was entered as "n" in every session; the researcher confirmed the
  phone was the project A142 for all sessions.
- Detector: the researcher reports checking the walking detector on the A142
  before the study (seated/walking), but these checks were not recorded. The
  original default thresholds were kept (confirmed in every session's metadata).
- Session length inside the app (setup to end, including briefings and ratings):
  1.8–3.5 minutes per main participant. Individual trials took 11–29 s.

## Primary result (preregistered)

Interface × Context interaction on log completion time,
`(log AW − log SW) − (log AS − log SS)`, n = 11:
mean = +0.002, 95% CI [−0.125, +0.130], dz = 0.01, paired t p = 0.97,
Wilcoxon p = 0.97. **No interaction was detected.** The CI is wide; with n = 11
this does not show that the interfaces are equivalent.

## Secondary results

| Condition | Trials | Errors | Mean correct time (s) | Misses per tap | Time in non-Full layout |
|---|---|---|---|---|---|
| Static, Seated | 12 | 1 (8%) | 15.6 | 0.036 | 0% |
| Adaptive, Seated | 12 | 0 | 16.3 | 0.055 | 0% |
| Static, Walking | 12 | 0 | 21.2 | 0.088 | 0% |
| Adaptive, Walking | 12 | 0 | 21.9 | 0.008 | 68% |

- **Manipulation check (walking is harder, Static):** walking was about 38% slower
  (log diff +0.32, 95% CI [0.20, 0.45], dz = 1.75, p < 0.001). The walking
  manipulation worked.
- **C2, Adaptive vs Static while walking:** +0.6 s (log +0.023, 95% CI
  [−0.055, +0.101], p = 0.53). No speed benefit was detected.
- **C3, seated noninferiority (10% margin):** seated Adaptive/Static ratio upper
  one-sided 95% bound = 1.149, above 1.10, so **noninferiority was not shown**
  (mean difference +0.5 s, p = 0.64, also not a detected slowdown).
- **Adaptation behaviour (descriptive, not a C1 test):** every Adaptive-Walking
  trial adapted, with exactly 3 mode changes, spending 60–79% of the trial in a
  simplified layout. No seated trial (Adaptive or Static) left the Full layout,
  so no seated false triggers were seen in these 24 seated trials.
- **Misses per tap while walking** were lower with Adaptive (0.008) than Static
  (0.088). Descriptive only; not a preregistered test.

## Workload (raw 1–7 ratings, means; exploratory, uncorrected)

| Condition | Mental | Physical | Temporal | Effort | Frustration | Performance (higher = better) |
|---|---|---|---|---|---|---|
| Static, Seated | 1.17 | 1.08 | 1.17 | 1.25 | 1.33 | 6.92 |
| Adaptive, Seated | 1.00 | 1.00 | 1.00 | 1.00 | 1.17 | 7.00 |
| Static, Walking | 1.83 | 2.17 | 2.08 | 2.33 | 2.83 | 6.17 |
| Adaptive, Walking | 1.83 | 1.92 | 1.92 | 1.92 | 2.00 | 6.83 |

While walking, participants rated their own performance higher with Adaptive
(Wilcoxon p = 0.016) and frustration somewhat lower (p = 0.063). These are
exploratory, uncorrected tests; ratings are near the floor overall.

## Preference

Adaptive 4, Static 2, No preference 6 (n = 12). No comments were left.

## Task-set difficulty

Mean correct time by set: 18.3 s, 18.9 s, 19.2 s, 18.8 s (sets 1–4), so the
sets were of similar difficulty.

## Interpretation and limitations

The adaptive interface switched reliably while walking and never while seated in
this sample, but it did not make ordering faster. Its possible benefits show up
only in exploratory measures (fewer missed taps, better self-rated performance,
lower frustration while walking). Limitations: n = 12 detects only large effects;
one researcher ran all sessions, which allows experimenter bias; the detector
was checked informally beforehand but the checks were not recorded, so detector
accuracy cannot be reported; only one pilot; very short
tasks (about 20 s) with ratings near the floor; partly crossed task sets; all
sessions on one device. C1 (detector accuracy) was not tested.
