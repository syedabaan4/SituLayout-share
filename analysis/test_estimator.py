"""Software checks using SYNTHETIC values only."""
import json
from pathlib import Path
import tempfile
import unittest

import pandas as pd
from estimator_common import DEFAULTS, LEGACY_DEFAULTS, digest, leakage_check, load_recordings, metrics, predict, recording_version, settings_hash


class EstimatorTests(unittest.TestCase):
    def test_classifier_order_and_invalid(self):
        f = pd.DataFrame(dict(std=[0., 1.4, 3.6, .4, 5.], cadence=[0., 1.8, 3.2, .4, 2.],
                              valid=[True, True, True, True, False],
                              truth=["still", "walking", "running", "other", "other"]))
        self.assertEqual(list(predict(f, LEGACY_DEFAULTS)), list(f.truth))
        self.assertEqual(metrics(f, LEGACY_DEFAULTS)["accuracy"], 1.)
        with self.assertRaisesRegex(ValueError, 'needs rhythm diagnostics'):
            predict(f, DEFAULTS)

    def test_rhythm_confirmation_fresh_steps_and_recording_boundaries(self):
        f = pd.DataFrame(dict(std=[1.4] * 8, cadence=[1.8] * 8, valid=[True] * 8,
            peaks=[5] * 8, interval_cv=[.1, .1, .7, .1, .1, .1, .1, .1],
            peak_span=[.8] * 8, peak_age_periods=[.3] * 8,
            t_ms=[1000, 2000, 3000, 4000, 5000, 1000, 2000, 5000],
            last_peak_ms=[900, 1900, 2900, 3900, 3900, 900, 1900, 4900],
            recording=['A'] * 5 + ['B'] * 3, motion_algorithm=['rhythm-v2'] * 8))
        self.assertEqual(list(predict(f, DEFAULTS)),
            ['other', 'walking', 'other', 'other', 'other', 'other', 'walking', 'other'])

    def test_version_and_recording_config_are_required(self):
        with self.assertRaisesRegex(ValueError, 'Do not mix'):
            recording_version(pd.DataFrame({'motion_algorithm': ['rhythm-v2', 'legacy-v1']}))
        with tempfile.TemporaryDirectory(prefix='SYNTHETIC_') as root:
            path = Path(root) / 'SYNTHETIC_features.csv'
            pd.DataFrame(dict(participant_id=[999], hold_style=['SYNTHETIC'], label=['still_seated'],
                label_onset_ms=[0], t_ms=[1000], std=[0.], cadence=[0.], valid=[True], applied_mode=['full'],
                motion_algorithm=['rhythm-v2'])).to_csv(path, index=False)
            with self.assertRaisesRegex(ValueError, 'requires recording metadata'):
                load_recordings(root)
            meta = dict(motion_algorithm='rhythm-v2', interrupted=False,
                        cfg={**DEFAULTS, 'sensorPeriodMs': 20, 'windowSec': 3., 'peakMin': 1., 'peakMinSpacingMs': 300})
            path.with_name('SYNTHETIC_metadata.json').write_text(json.dumps(meta), encoding='utf-8')
            frame, _ = load_recordings(root)
            self.assertEqual(frame.attrs['fixed_motion_settings']['walkConfirmWindows'], 2)
            meta['interrupted'] = True
            path.with_name('SYNTHETIC_metadata.json').write_text(json.dumps(meta), encoding='utf-8')
            with self.assertRaisesRegex(ValueError, 'Use complete'):
                load_recordings(root)

    def test_leakage_even_renamed_or_same_person_and_tampering(self):
        with tempfile.TemporaryDirectory() as root:
            tune, held = Path(root)/"tuning", Path(root)/"held_out"
            tune.mkdir(); held.mkdir()
            path = held/"renamed.csv"; path.write_text("SYNTHETIC", encoding="utf-8")
            fitted = dict(tuning_root=str(tune), thresholds=DEFAULTS.copy(),
                          settings_sha256=settings_hash(DEFAULTS), training_sha256=[digest(path)],
                          training_participants=["1"])
            frame = pd.DataFrame(dict(participant_id=[2]))
            with self.assertRaisesRegex(ValueError, "content hash"):
                leakage_check(held, frame, [path], fitted)
            fitted["training_sha256"] = []
            leakage_check(held, frame, [path], fitted)
            frame.participant_id = 1
            with self.assertRaisesRegex(ValueError, "Participant overlap"):
                leakage_check(held, frame, [path], fitted)
            fitted["thresholds"]["stillStdMax"] = 99
            with self.assertRaisesRegex(ValueError, "changed after fitting"):
                leakage_check(held, frame, [path], fitted)


if __name__ == "__main__":
    unittest.main()
