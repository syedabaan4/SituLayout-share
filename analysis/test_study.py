"""Statistical plumbing checks, all inputs SIMULATED."""
import tempfile
from pathlib import Path
import unittest

import numpy as np
from simulate_session import simulate
from study_common import contrasts, paired_summary, reduce_sessions
from tap_agreement import compare
from audit_session import audit


class StudyTests(unittest.TestCase):
    def test_known_difference_ci_and_zero_wilcoxon(self):
        result = paired_summary([1, 2, 3, 4])
        self.assertEqual(result["mean"], 2.5)
        self.assertLess(result["ci95"][0], 2.5)
        self.assertGreater(result["ci95"][1], 2.5)
        self.assertAlmostEqual(result["dz"], 2.5/np.std([1, 2, 3, 4], ddof=1))
        self.assertEqual(paired_summary([0, 0, 0])["wilcoxon_p"], 1.)

    def test_pilot_exclusion_incorrect_trial_and_interaction(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder); simulate(root)
            trials, tlx, excluded, prefs = reduce_sessions(sorted(root.glob("SIMULATED_study_P*.csv")))
            self.assertEqual(len(trials), 64)
            self.assertEqual(len(tlx), 64)
            self.assertEqual(len(excluded), 1)
            self.assertEqual((~trials.correct).sum(), 1)
            result = contrasts(trials)
            self.assertEqual(result["primary_interaction_log_time"]["n"], 15)
            self.assertLess(result["primary_interaction_log_time"]["mean"], 0)
            report, joined = compare(root/"SIMULATED_annotations.csv", root/"SIMULATED_study_P1_demo.csv")
            self.assertEqual(report["matched"], 50)
            self.assertEqual(report["agreement"], .98)
            report = audit(root/"SIMULATED_study_P1_demo.csv", root/"SIMULATED_sensors_P1_demo.csv")
            self.assertTrue(report["mechanical_checks_passed"], report["issues"])


if __name__ == "__main__":
    unittest.main()
