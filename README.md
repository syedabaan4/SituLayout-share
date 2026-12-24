# SituLayout

An offline Android app, built with Flutter, that adapts a food-ordering interface
to the user's situation. It estimates walking and lighting conditions from phone
sensors and switches between Standard, Simplified and Essential layouts. It also
includes the tools used to run and log a usability study.

## Run the app

Requires Flutter 3.47.7 and an Android device (API 24 or later).

```
flutter pub get
flutter test
flutter run
```

## Study results

See [docs/STUDY_RESULTS.md](docs/STUDY_RESULTS.md) for the findings and limitations,
and [docs/study_results](docs/study_results) for the output tables and plots.
Participants are identified only by number. Raw session recordings are not included.

## Analysis

Requires Python 3.13.

```
pip install -r analysis/requirements.txt
python -m unittest discover -s analysis -p "test_*.py"
```

Each script in `analysis/` supports `--help`.

Menu photos are from [Pexels](https://www.pexels.com).
