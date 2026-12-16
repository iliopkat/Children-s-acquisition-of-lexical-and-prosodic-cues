# Distinguishing between request and permission in directives: data and analysis

Data, analysis scripts, result tables and figures

> Despina Oikonomou, Vina Tsakali, Mary Baltazani, Katerina Iliopoulou, Irini Amanaki,
> Manuela Genitsaridi, Mary Kaniadaki, Danae Karatzanou & Marina Mastrokosta.
> *Distinguishing between request and permission in directives: Children's acquisition of
> lexical and prosodic cues.* Submitted to Proceedings of Experiments in Linguistic Meaning (ELM).


## The study

Greek-speaking children (3 to 6 years) and adults heard a directive and chose which of two
characters it was addressed to: an eager one, who wants to do the action, or an uneager one,
who does not. A permission is expected to go to the eager character and a request to the
uneager one.

There were four kinds of directive, with six items each:

| Condition | Stimulus | Expected choice |
| --- | --- | --- |
| `can` | modal verb *boris* 'you can' | eager |
| `must` | modal verb *prepi* 'you must' | uneager |
| `Vnpa` | imperative with the permission contour | eager |
| `RMnpa` | imperative with the request contour | uneager |

The data come from 126 participants: 22 children aged 3-4, 27 aged 4-5, 26 aged 5-6, and
51 adults. Each participant gave 24 responses, 3,024 in total.

## Repository structure

```
data/
  clean_ascii.csv     trial-level responses, one row per trial
scripts/              the analysis, numbered in the order it runs
outputs/
  main_model/         contrasts and estimates from the final model
  sensitivity/        the same contrasts from two alternative models
  link_model/         coefficients of the follow-up model
  logs/               what each R script printed when it was run
figures/              Figures 3, 5 and 6
run_all.sh            runs everything
LICENSE               CC BY 4.0
```

## Data

`data/clean_ascii.csv` has one row per trial and five columns:

| Column | Values | Meaning |
| --- | --- | --- |
| `pid` | P001 to P126 | Participant id. P001 to P075 are children, P076 to P126 are adults. |
| `group` | `3-4`, `4-5`, `5-6`, `Adults` | Age band in years at testing |
| `condition` | `can`, `must`, `Vnpa`, `RMnpa` | Type of directive heard on the trial |
| `trial_num` | 1 to 25, no 6 | Item number. There are 24 items, and each belongs to one condition. |
| `response` | `Want`, `Not want`, `Uncertain` | Character chosen |

The items of each condition are: `can` 1, 16, 18, 21, 23, 25; `must` 2, 17, 19, 20, 22, 24;
`Vnpa` 4, 7, 8, 10, 13, 14; `RMnpa` 3, 5, 9, 11, 12, 15.

The two contours differ as follows. Vnpa has the nuclear pitch accent on the verb, with a
falling edge tone. RMnpa has a low nuclear pitch accent on the object, with a rising or
non-falling edge tone.

The file holds no names, dates of birth, exact ages or lab participant codes. The ids P001 to
P126 were assigned for this file. `scripts/00_make_clean_data.py` shows how the file was made
from the lab's trial export. The export itself is not public, so this script is here as
documentation and is not part of `run_all.sh`.

Responses are `Want` (the eager character, 1,295 trials), `Not want` (the uneager character,
1,704 trials) or `Uncertain` (25 trials). The `Uncertain` responses are left out of the
models, which leaves 2,999 trials.

## Running the analysis

You need R with the packages `lme4`, `emmeans` and `ggplot2`, and Python 3 with `pandas`,
`numpy`, `scipy` and `matplotlib`. 

### Versions

The files in this repository were produced with:

| Software | Version |
| --- | --- |
| R | 4.5.2 |
| lme4 | 1.1-38 |
| emmeans | 2.0.5 |
| ggplot2 | 4.0.5 |
| Python | 3.12 |
| matplotlib | 3.11.2 |
| numpy | 2.5.5 |
| pandas | 3.1.2 |
| scipy | 1.18.1 |


## The scripts

| Script | What it does | Writes |
| --- | --- | --- |
| `00_make_clean_data.py` | Makes the public data file from the lab's trial export | `data/clean_ascii.csv` |
| `01_fit.R` | Prepares the data and fits the first two models | models |
| `02_slopes.R` | Compares random-slope structures and selects the final model | models |
| `03_contrasts.R` | Likelihood-ratio tests and all contrasts reported in the paper | `outputs/main_model/final_*.csv`, `outputs/sensitivity/*.csv` |
| `04_sens.R` | Prints the contrasts of the two alternative models side by side | log only |
| `05_child.R` | Refits the children-only model with two optimisers | log only |
| `06_export_emm.R` | Exports model estimates on the logit scale and pairwise comparisons | `outputs/main_model/emm_*.csv` |
| `07_fig3_model_fit.py` | Figure 3 | `figures/fig3` |
| `08_lexical_prosodic_link.R` | Follow-up model on the children's imperative trials | `outputs/link_model/` |
| `09_fig5_per_child.py` | Figure 5 | `figures/fig5` |
| `10_fig6_odds_ratios.py` | Figure 6 | `figures/fig6` |

## The models

The dependent variable is the choice of the eager character (1) or the uneager character (0).
All models are mixed-effects logistic regressions fitted with `lme4::glmer`.

**Final model** (`m4` in the scripts):

```
eager ~ condition * group + (1 + force + cue | participant) + (1 | item)
```

`force` separates permission-type stimuli (`can`, `Vnpa`) from request-type stimuli (`must`,
`RMnpa`). `cue` separates lexical stimuli (`can`, `must`) from prosodic ones (`Vnpa`, `RMnpa`).
`02_slopes.R` shows how this random-effects structure was chosen.

**Contrast tables.** `03_contrasts.R` writes four tables for each model:

| Table | Question |
| --- | --- |
| A | Does each condition in each group differ from chance (50%)? |
| B | Within each group, is *boris* distinguished from *prepi*, and Vnpa from RMnpa? |
| C | Within each condition, do the age groups differ? |
| D | Does a distinction grow from one age group to the next? |

The tables hold uncorrected p-values (`p.value`) and Holm-corrected ones (`p.holm`).

**Sensitivity checks.** The same tables are produced for a model with random intercepts only
(`interceptonly_*`) and for the final model fitted to the children alone (`childrenonly_*`).

**Follow-up model** (`08_lexical_prosodic_link.R`). On the children's imperative trials, it
tests whether children who distinguish *boris* from *prepi* also distinguish the two contours:

```
eager ~ contour * group + lexsum + lexdiff + contour:lexdiff + (1 | participant) + (1 | item)
```

`lexdiff` is a child's number of eager choices after *boris* minus the number after *prepi*.
`lexsum` is the child's mean number of eager choices in the modal trials.

### A note on convergence warnings

The final model converges without a warning. Two other models give an lme4 convergence
warning (a gradient slightly above the tolerance): the final model without the interaction,
which is only used for the likelihood-ratio test, and the children-only model. `05_child.R`
checks the children-only model by fitting it with two optimisers. Both reach the same
log-likelihood and nearly the same estimates, as `outputs/logs/05_child.txt` shows.

## Figures

| Figure | File | Shows |
| --- | --- | --- |
| 4 | `fig4_participant_means_with_model_fit.png` | Per-participant means by age group, with the observed mean next to the model estimate |
| 5 | `fig5_lexical_vs_prosodic_distinction_per_child.png` | Lexical against prosodic distinction, one dot per child |
| 6 | `fig6_lexical_prosodic_link_odds_ratios.png` | Strength of the link between the two distinctions, by age group |

<!-- TODO: check these numbers against the figure numbers in the final version of the paper. -->

## Acknowledgement

The main analysis (scripts 01 to 07) builds on Felix Golcher's analysis in:

> Oikonomou, D., Golcher, F. & Alexiadou, A. (2020). Quantifier scope and information structure
> in Greek. *Glossa: a journal of general linguistics* 5(1): 81. https://doi.org/10.5334/gjgl.1183

## Licence

The data, scripts, tables and figures in this repository are released under the
[Creative Commons Attribution 4.0 International licence](https://creativecommons.org/licenses/by/4.0/)
(CC BY 4.0). You may use and adapt them if you give credit by citing the paper above.
The full text is in `LICENSE`.

## Contact

Questions about the data, the analysis or this repository go to Katerina Iliopoulou, who is
responsible for the analysis and maintains the repository. The easiest way is to open an
issue here.

Questions about the paper go to the corresponding author, Despina Oikonomou.
