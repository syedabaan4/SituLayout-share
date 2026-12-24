"""Generate SIMULATED software-demo logs. Never use these as participant evidence."""
import argparse
import csv
import json
from pathlib import Path

import numpy as np

EVENTS = "ts_ms t_rel_ms participant_id condition_index interface context task_set screen event target_id x y layout_mode hands vision detail".split()
SENSORS = "ts_ms t_rel_ms participant_id condition_index interface context task_set motion_class std cadence lux raw_hands raw_vision hands vision would_be_mode applied_mode".split()
SQUARE = ["ABDC", "BCAD", "CDBA", "DACB"]
TARGETS, NOTES = [1, 2, 5, 4], ["No onions", "Extra sauce", "Leave at door", "No onions"]


def writer(path, columns, kind="SIMULATED"):
    stream = path.open("w", newline="", encoding="utf-8")
    stream.write(f"# {kind} GENERATED SOFTWARE DEMONSTRATION; NOT HUMAN DATA\n")
    out = csv.DictWriter(stream, fieldnames=columns); out.writeheader()
    return stream, out


def simulate(out):
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(1042)
    for person in range(1, 18):
        stream, events = writer(out/f"SIMULATED_study_P{person}_demo.csv", EVENTS)
        sensor_stream, sensors = writer(out/f"SIMULATED_sensors_P{person}_demo.csv", SENSORS)
        pilot = person == 17
        base = dict(participant_id=person, condition_index=0, interface="Static", context="Seated", task_set=1,
                    screen="menu", layout_mode="full", hands="available", vision="available")
        epoch = 1800000000000 + person*1000000
        pointer = 0
        def event(name, t, payload=None, **extra):
            events.writerow({**base, "ts_ms":epoch+t, "t_rel_ms":t, "event":name,
                             "detail":json.dumps(payload or {}), **extra})
        event("study_start", 0, {"pilot":pilot,"device_note":"SIMULATED DEVICE","notes":"SIMULATED"})
        for index, code in enumerate(SQUARE[(person-1)%4]):
            interface = "Adaptive" if code in "BD" else "Static"
            context = "Walking" if code in "CD" else "Seated"
            task = (index+((person-1)//4)%4)%4
            base.update(condition_index=index, interface=interface, context=context, task_set=task+1,
                        layout_mode="full", screen="menu")
            epoch += 100000
            means = {"A":28., "B":28.5, "C":45., "D":34.}
            duration = round(means[code]*np.exp(rng.normal(0,.075))*1000)
            event("condition_start", 0, {"code":code,"pilot":pilot,"curation":True,"enlargement":True})
            event("task_start", 0, {"target":TARGETS[task],"note":NOTES[task]})
            event("screen_enter", 0)
            if code == "D":
                base["layout_mode"] = "reduced"
                event("mode_change", 3000, {"mode":"reduced","reason":"SIMULATED walking"})
            for tap in range(16):
                pointer += 1
                kind = "drag" if tap == 6 else "miss" if tap == 9 else "hit"
                event(kind, 4000+tap*800, {"pointer":pointer,"distance_dp":30 if kind=="drag" else 0},
                      target_id="menu.card.1" if kind=="hit" else "", x=120, y=350)
            event("milestone_item_added", 18000)
            event("milestone_qty_3", 19000)
            event("milestone_note_set", 20000)
            event("order_placed", duration-1500)
            event("task_end", duration, {"correct":not(person==4 and code=="C"),"duration_ms":duration})
            event("tlx_submitted", duration, {k:int(rng.integers(2,6)) for k in
                  ["mental","physical","temporal","effort","frustration","overall_performance"]})
            event("condition_end", duration)
            for ms in range(0,duration,1000):
                active = code=="D" and ms>=3000
                sensors.writerow(dict(ts_ms=epoch+ms,t_rel_ms=ms,participant_id=person,condition_index=index,
                    interface=interface,context=context,task_set=task+1,motion_class="walking" if context=="Walking" else "still",
                    std=1.4 if context=="Walking" else .04,cadence=1.8 if context=="Walking" else 0,lux=100,
                    raw_hands="affected" if context=="Walking" else "available",raw_vision="slightlyAffected" if context=="Walking" else "available",
                    hands="affected" if context=="Walking" else "available",vision="slightlyAffected" if context=="Walking" else "available",
                    would_be_mode="reduced" if context=="Walking" else "full",applied_mode="reduced" if active else "full"))
        event("preference_submitted", duration, {"preference":"No preference","comment":"SIMULATED"})
        event("study_end", duration)
        stream.close(); sensor_stream.close()
    # Independent-annotation format demonstration; intentionally one disagreement.
    source = out/"SIMULATED_study_P1_demo.csv"
    with source.open(encoding="utf-8") as f:
        rows = list(csv.DictReader(line for line in f if not line.startswith("#")))
    stream, annotations = writer(out/"SIMULATED_annotations.csv", ["participant_id","condition_index","pointer","classification"])
    taps = [r for r in rows if r["event"] in ["hit","miss","drag"]][:50]
    for i, r in enumerate(taps):
        annotations.writerow(dict(participant_id=1,condition_index=r["condition_index"],
            pointer=json.loads(r["detail"])["pointer"],classification="miss" if i==0 else r["event"]))
    stream.close()


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", required=True, type=Path)
    simulate(p.parse_args().out)
