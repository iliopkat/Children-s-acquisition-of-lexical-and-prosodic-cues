"""Figure 6: how strongly the lexical distinction is linked to the prosodic distinction.

Odds ratios with 95% intervals for the contour x lexical distinction term: one per age group
(model C) and one for all children together (model B), from 08_lexical_prosodic_link.R.

Reads outputs/link_model/08_lexical_prosodic_link_coefficients.csv.
Run from the repository root:  python scripts/10_fig6_odds_ratios.py
"""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.ticker import FixedFormatter, FixedLocator, NullLocator

coefs = pd.read_csv("outputs/link_model/08_lexical_prosodic_link_coefficients.csv").set_index(["model", "term"])

# label, (model, term), number of children, vertical position
ROWS = [
    ("3–4 years",    ("C", "contour:group3-4:lexdiff"), 22, 3.25),
    ("4–5 years",    ("C", "contour:group4-5:lexdiff"), 27, 2.25),
    ("5–6 years",    ("C", "contour:group5-6:lexdiff"), 26, 1.25),
    ("All children", ("B", "contour:lexdiff"),          75, 0),
]
DARK, RED, PANEL = "#3A3A3A", "#C0392B", "#EBEBEB"
TEXT_X = 3.35   # where the numbers start, right of the panel


def format_p(p):
    if p < 0.001:
        return "p < .001"
    text = f"p = {p:.3f}" if p < 0.01 else f"p = {p:.2f}"
    return text.replace("0.", ".")


plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11})
fig, ax = plt.subplots(figsize=(8.2, 3.6))

ax.set_facecolor(PANEL)
ax.grid(axis="x", color="white", lw=1)
ax.set_axisbelow(True)
for spine in ax.spines.values():
    spine.set_visible(False)
ax.tick_params(length=0)
ax.axvline(1, color="#6E6E6E", lw=1.2, ls=(0, (4, 3)), zorder=1)   # odds ratio of 1: no link
ax.axhline(0.62, color="white", lw=2, zorder=1)                     # sets "All children" apart

for label, key, n, y in ROWS:
    row = coefs.loc[key]
    low, high = row["OR.lo"], row["OR.hi"]
    overall = label == "All children"

    ax.plot([low, high], [y, y], color=DARK, lw=2.2, solid_capstyle="butt", zorder=2)
    for x in (low, high):
        ax.plot([x, x], [y - 0.11, y + 0.11], color=DARK, lw=2.2, zorder=2)
    ax.scatter(row.OR, y, s=150 if overall else 95, marker="D" if overall else "o",
               color=RED, edgecolor=PANEL, lw=1.2, zorder=3)
    ax.text(TEXT_X, y, f"{row.OR:.2f}  [{low:.2f}, {high:.2f}]   {format_p(row.p)}",
            va="center", ha="left", fontsize=10.5, clip_on=False)

ax.set_yticks([y for *_, y in ROWS])
ax.set_yticklabels([f"{label} (n = {n})" for label, _, n, _ in ROWS])
ax.set_ylim(-0.6, 3.85)

ax.set_xscale("log")
ax.set_xlim(0.6, 3.0)
ax.xaxis.set_major_locator(FixedLocator([0.75, 1, 1.5, 2, 3]))
ax.xaxis.set_major_formatter(FixedFormatter(["0.75", "1", "1.5", "2", "3"]))
ax.xaxis.set_minor_locator(NullLocator())

ax.text(TEXT_X, 3.95, "OR  [95% CI]", va="bottom", ha="left", fontsize=10, color="#444444", clip_on=False)
ax.text(1.03, -0.5, "stronger link →", va="center", ha="left", fontsize=9.5, color="#444444")
ax.text(0.97, -0.5, "no link", va="center", ha="right", fontsize=9.5, color="#444444")
ax.set_xlabel("Odds ratio: change in the Vnpa vs RMnpa distinction\n"
              "per one-choice increase in the boris − prepi difference (log scale)")

fig.subplots_adjust(left=0.24, right=0.66, bottom=0.26, top=0.9)
fig.savefig("figures/fig6_lexical_prosodic_link_odds_ratios.png", dpi=200)
