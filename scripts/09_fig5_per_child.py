"""Figure 5: lexical distinction against prosodic distinction, one dot per child.

  x  eager choices after boris minus eager choices after prepi   (percentage points)
  y  eager choices after Vnpa  minus eager choices after RMnpa   (percentage points)

The red line is the prediction of model C from 08_lexical_prosodic_link.R.

Reads data/clean_ascii.csv and outputs/link_model/08_lexical_prosodic_link_coefficients.csv.
Run from the repository root:  python scripts/09_fig5_per_child.py
"""
import math

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

GROUP_LABEL = {"3-4": "3–4 years", "4-5": "4–5 years", "5-6": "5–6 years"}
DASHED = (0, (4, 3))


# ---- Model C: fixed effects and random-intercept SDs

coefs = pd.read_csv("outputs/link_model/08_lexical_prosodic_link_coefficients.csv")
coefs = coefs[coefs.model == "C"].set_index("term")
beta = coefs.estimate
random_sd = float(np.hypot(coefs.sd_participant.iloc[0], coefs.sd_item.iloc[0]))

# Gauss-Hermite nodes, to average predicted probabilities over the random intercepts.
gh_nodes, gh_weights = np.polynomial.hermite_e.hermegauss(40)
gh_weights = gh_weights / gh_weights.sum()


def mean_probability(eta):
    return float(np.sum(gh_weights / (1 + np.exp(-(eta + random_sd * gh_nodes)))))


def predicted_prosodic_distinction(group, lexdiff, lexsum):
    """Predicted Vnpa minus RMnpa difference (percentage points) for a child of this group."""
    base = (beta["(Intercept)"] + beta.get(f"group{group}", 0.0)
            + beta["lexsum"] * lexsum + beta["lexdiff"] * lexdiff)
    contour = (beta["contour"] + beta.get(f"contour:group{group}", 0.0)
               + beta[f"contour:group{group}:lexdiff"] * lexdiff)
    return 100 * (mean_probability(base + 0.5 * contour) - mean_probability(base - 0.5 * contour))


# ---- Data: one row per child

trials = pd.read_csv("data/clean_ascii.csv")
trials = trials[(trials.group != "Adults") & trials.response.isin(["Want", "Not want"])].copy()
trials["eager"] = trials.response.eq("Want").astype(float)

child = trials.pivot_table(index=["group", "pid"], columns="condition", values="eager").reset_index()
child["lex"] = 100 * (child["can"] - child["must"])
child["pro"] = 100 * (child["Vnpa"] - child["RMnpa"])
# the same predictors as in the model
child["lexdiff"] = 6 * (child["can"] - child["must"])
child["lexsum"] = 6 * (child["can"] + child["must"]) / 2 - 3


def spread(n, step):
    """Offsets for n dots that share one position: one in the middle, the rest in rings around it."""
    points = [(0, 0)]
    ring = 1
    while len(points) < n:
        dots_in_ring = 6 * ring
        for i in range(dots_in_ring):
            angle = 2 * math.pi * i / dots_in_ring + (0.26 if ring % 2 == 0 else 0)
            points.append((ring * step * math.cos(angle), ring * step * math.sin(angle)))
        ring += 1
    return points[:n]


# ---- Plot

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11})
fig, axes = plt.subplots(1, 3, figsize=(11, 4.7), sharey=True)

for ax, (group, label) in zip(axes, GROUP_LABEL.items()):
    df = child[child.group == group].copy()

    ax.set_facecolor("#EBEBEB")
    ax.grid(color="white", lw=1)
    ax.set_axisbelow(True)
    for spine in ax.spines.values():
        spine.set_visible(False)
    ax.tick_params(length=0)
    ax.axhline(0, color="#8A8A8A", lw=1, ls=DASHED, zorder=1)
    ax.axvline(0, color="#8A8A8A", lw=1, ls=DASHED, zorder=1)

    # Model line. lexsum is set to its typical value at each lexdiff (a straight-line fit in this group).
    slope, intercept = np.polyfit(df.lexdiff, df.lexsum, 1)
    xs = np.linspace(df.lex.min(), df.lex.max(), 80)
    ys = [predicted_prosodic_distinction(group, x * 6 / 100, intercept + slope * x * 6 / 100) for x in xs]
    ax.plot(xs, ys, color="#C0392B", lw=1.8, zorder=2)

    # Children with the same pair of values are spread out so every dot stays visible.
    df["x_key"] = df.lex.round(1)
    df["y_key"] = df.pro.round(1)
    for _, same_spot in df.groupby(["x_key", "y_key"]):
        for (dx, dy), (_, row) in zip(spread(len(same_spot), 4.6), same_spot.iterrows()):
            ax.scatter(row.lex + dx, row.pro + dy, s=42, color="#3A3A3A", edgecolor="#EBEBEB", lw=0.8, zorder=3)

    ax.set_title(f"{label} (n = {len(df)})", loc="left", fontsize=12)
    ax.set_xlim(-62, 112)
    ax.set_ylim(-62, 112)
    ax.set_xticks([-50, 0, 50, 100])
    ax.set_yticks([-50, 0, 50, 100])
    ax.set_aspect("equal")
    ax.set_xlabel("Lexical distinction: boris − prepi\n(eager choices, percentage points)")

axes[0].set_ylabel("Prosodic distinction: Vnpa − RMnpa\n(eager choices, percentage points)")
fig.text(0.5, 0.01, "Each dot is one child. Dashed lines: no distinction. Red line: mixed-model prediction.",
         ha="center", fontsize=9.5, color="#444444")
fig.tight_layout(rect=(0, 0.06, 1, 1))
fig.savefig("figures/fig5_lexical_vs_prosodic_distinction_per_child.png", dpi=200)
