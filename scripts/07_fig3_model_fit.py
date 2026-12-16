"""Figure 3: per-participant means, the observed group mean and the model estimate, by age group.

Reads the trial data and one table written by 03_contrasts.R:
  data/clean_ascii.csv
  outputs/main_model/final_A_cells_vs_chance.csv

The figure design builds on Felix Golcher's analysis in Oikonomou, Golcher & Alexiadou (2020),
like scripts 01 to 06. The full reference is in 01_fit.R.

Run from the repository root:  python scripts/07_fig3_model_fit.py
"""
import os

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib.lines import Line2D

os.makedirs("figures", exist_ok=True)
plt.rcParams["font.family"] = "DejaVu Sans"

rng = np.random.default_rng(2026)   # fixed seed, so the bootstrap intervals are reproducible

GREY = "#EBEBEB"
DARK = "#333333"
BLOB = 22                            # marker area for one participant

GROUPS = ["3-4", "4-5", "5-6", "Adults"]
GROUP_LABEL = {"3-4": "3–4 years", "4-5": "4–5 years", "5-6": "5–6 years", "Adults": "Adults"}
CONDITIONS = ["can", "must", "Vnpa", "RMnpa"]
CONDITION_LABEL = {"can": "boris\n(can)", "must": "prepi\n(must)", "Vnpa": "Vnpa", "RMnpa": "RMnpa"}


# ---- Data: proportion of eager choices for each participant in each condition

trials = pd.read_csv("data/clean_ascii.csv")
trials = trials[trials.response != "Uncertain"].copy()
trials["eager"] = (trials.response == "Want").astype(int)

per_person = trials.groupby(["group", "pid", "condition"]).eager.mean().reset_index()
n_participants = per_person.groupby("group").pid.nunique()

model = pd.read_csv("outputs/main_model/final_A_cells_vs_chance.csv")


def bootstrap_ci(values, n_boot=2000):
    """Mean of the values with a 95% percentile bootstrap interval."""
    values = np.asarray(values)
    boot_means = rng.choice(values, (n_boot, len(values))).mean(axis=1)
    return values.mean(), np.percentile(boot_means, 2.5), np.percentile(boot_means, 97.5)


# ---- Plot

fig, axes = plt.subplots(2, 2, figsize=(11.6, 8.6), sharey=True)

for ax, group in zip(axes.ravel(), GROUPS):
    ax.set_facecolor(GREY)
    ax.grid(True, color="white", lw=1)
    ax.set_axisbelow(True)
    for spine in ax.spines.values():
        spine.set_visible(False)
    ax.tick_params(length=3, color="#555555")

    for x, condition in enumerate(CONDITIONS):
        rows = per_person[(per_person.group == group) & (per_person.condition == condition)]
        values = rows.eager.values

        # one dot per distinct value; its area shows how many participants have that value
        levels, counts = np.unique(np.round(values, 3), return_counts=True)
        ax.scatter([x] * len(levels), levels, s=counts * BLOB, color=DARK, alpha=0.55, linewidths=0, zorder=2)

        # observed mean with bootstrap interval
        mean, low, high = bootstrap_ci(values)
        ax.plot([x - 0.08] * 2, [low, high], color="red", lw=3.5, zorder=3)
        ax.scatter([x - 0.08], [mean], s=190, color="red", zorder=4)

        # model estimate with confidence interval
        est = model[(model.group == group) & (model.condition == condition)].iloc[0]
        ax.errorbar([x + 0.12], [est.prob],
                    yerr=[[est.prob - est["asymp.LCL"]], [est["asymp.UCL"] - est.prob]],
                    fmt="o", mfc="none", mec="black", ecolor="black", capsize=4, ms=7, lw=1.2, zorder=5)

    ax.set_xticks(range(4))
    ax.set_xticklabels([CONDITION_LABEL[c] for c in CONDITIONS])
    ax.set_xlim(-0.6, 3.6)
    ax.set_ylim(-0.05, 1.05)
    ax.set_yticks([0, 0.25, 0.5, 0.75, 1])
    ax.set_title(f"{GROUP_LABEL[group]} (n = {n_participants[group]})", fontsize=12, loc="left")

for ax in axes[:, 0]:
    ax.set_ylabel("Per-participant mean response\n(proportion of eager-character choices)", fontsize=11)
for ax in axes[1, :]:
    ax.set_xlabel("Condition")

handles = [Line2D([], [], marker="o", color="red", lw=3.5, ms=12),
           Line2D([], [], marker="o", color="black", mfc="none", lw=1.2, ms=7)]
fig.legend(handles, ["observed mean\n(bootstrap 95% CI)", "model estimate\n(95% CI)"], frameon=False,
           loc="center left", bbox_to_anchor=(0.80, 0.62), labelspacing=1.2)

sizes = (1, 5, 10, 20)
size_handles = [plt.scatter([], [], s=s * BLOB, color=DARK, alpha=0.6, linewidths=0) for s in sizes]
fig.legend(size_handles, [str(s) for s in sizes], title="№ of participants", frameon=False,
           loc="center left", bbox_to_anchor=(0.80, 0.38), labelspacing=1.2)

fig.tight_layout(rect=[0, 0, 0.80, 1])
fig.savefig("figures/fig3_participant_means_with_model_fit.png", dpi=200)
