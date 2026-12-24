"""Write explicit synthetic/simulated provenance before CSV column headers."""
from pathlib import Path


def write_csv(frame, path, **kwargs):
    path = Path(path)
    marker = "SIMULATED" if "SIMULATED" in path.name else "SYNTHETIC" if "SYNTHETIC" in path.name else None
    with path.open("w", encoding="utf-8", newline="") as stream:
        if marker:
            stream.write(f"# {marker}: SOFTWARE DEMONSTRATION ONLY; NOT HUMAN EVIDENCE\n")
        frame.to_csv(stream, **kwargs)
