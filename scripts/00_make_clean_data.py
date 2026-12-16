"""Make data/clean_ascii.csv from the lab's trial export.

The export itself is not part of this repository because it holds the lab's participant
codes. This script documents how the public file was made:

  - keep the four groups analysed in the paper (3-4, 4-5, 5-6 years, adults)
  - replace the participant codes with P001 to P126
  - shorten the age-band labels
  - write every "Unsure" response as "Uncertain"

Usage:  python scripts/00_make_clean_data.py <trial export csv> data/clean_ascii.csv
"""
import sys

import pandas as pd

GROUPS = {
    "03y 01m – 04y 00m": "3-4",
    "04y 01m – 04y 12m": "4-5",
    "05y 01m – 05y 12m": "5-6",
    "Adults": "Adults",
}

export_path, clean_path = sys.argv[1], sys.argv[2]

trials = pd.read_csv(export_path)
trials = trials[trials.age_range.isin(GROUPS)]

# New ids follow the alphabetical order of the old codes.
codes = sorted(trials.participant_id.unique())
new_id = {code: f"P{number:03d}" for number, code in enumerate(codes, start=1)}

clean = pd.DataFrame({
    "pid": trials.participant_id.map(new_id),
    "group": trials.age_range.map(GROUPS),
    "condition": trials.condition,
    "trial_num": trials.trial_num,
    "response": trials.response.replace("Unsure", "Uncertain"),
})

# 126 participants with 24 trials each.
assert clean.pid.nunique() == 126
assert (clean.groupby("pid").size() == 24).all()

clean.to_csv(clean_path, index=False, lineterminator="\n")
print(f"{len(clean)} trials from {clean.pid.nunique()} participants written to {clean_path}")
