"""SYNTHETIC labelled feature tables for exercising evaluator CLI, not sensor evidence."""
import argparse
import csv
from pathlib import Path

import numpy as np


def main(root):
    rng = np.random.default_rng(1042)
    columns = "ts_ms t_ms participant_id device_note hold_style label label_onset_ms std cadence peaks samples valid motion_class lux raw_hands raw_vision hands vision would_be_mode applied_mode".split()
    for person in range(1, 5):
        folder = root/("held_out" if person == 4 else "tuning")
        folder.mkdir(parents=True, exist_ok=True)
        path = folder/f"SYNTHETIC_calibration_P{person}_features.csv"
        with path.open("w", encoding="utf-8", newline="") as stream:
            stream.write("# SYNTHETIC planted features and mode timings; NOT raw sensor recordings\n")
            writer = csv.DictWriter(stream, fieldnames=columns); writer.writeheader()
            for second in range(120):
                label = ["still_seated", "walking_hand", "still_seated", "running"][second//30]
                moving = label != "still_seated"
                since = second%30
                mode = "essential" if label=="running" and since>=4 else "reduced" if label=="walking_hand" and since>=4 else "full"
                if label=="still_seated" and second>=60 and since<5:
                    mode = "reduced"
                std = max(0, rng.normal(3.6 if label=="running" else 1.4 if moving else .04,.01))
                writer.writerow(dict(ts_ms=1800000000000+second*1000,t_ms=second*1000,participant_id=person,
                    device_note="SYNTHETIC DEVICE",hold_style="one_hand" if person%2 else "two_hands",
                    label=label,label_onset_ms=(second//30)*30000,std=std,
                    cadence=3.2 if label=="running" else 1.8 if moving else 0,peaks=0,samples=150,valid=True,
                    motion_class="running" if label=="running" else "walking" if moving else "still",lux=100,
                    raw_hands="affected" if moving else "available",raw_vision="available",
                    hands="affected" if moving else "available",vision="available",would_be_mode=mode,applied_mode=mode))


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, required=True)
    main(p.parse_args().out)
