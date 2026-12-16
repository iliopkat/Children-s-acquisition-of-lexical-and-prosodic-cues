# 05_child.R
# Convergence check for the children-only model: fit it with two optimisers and
# compare log-likelihood and fixed effects.
#
# Part of the analysis that builds on Oikonomou, Golcher & Alexiadou (2020), see 01_fit.R.
#
# Run from the repository root:  Rscript scripts/05_child.R

suppressMessages(library(lme4))
options(width = 200, digits = 3)

d  <- readRDS("outputs/models/d.rds")
dc <- droplevels(d[d$group != "Adults", ])

controls <- list(
  nloptwrap   = glmerControl(optimizer = "nloptwrap",   optCtrl = list(maxeval = 2e5)),
  Nelder_Mead = glmerControl(optimizer = "Nelder_Mead", optCtrl = list(maxfun = 2e5))
)

for (optimiser in names(controls)) {
  m <- glmer(eager ~ condition * group + (1 + force + cue | participant) + (1 | item),
             data = dc, family = binomial, control = controls[[optimiser]])
  cat("\n==", optimiser, "\n")
  cat("logLik:", logLik(m), "  singular:", isSingular(m), "\n")
  cat("messages:", paste(m@optinfo$conv$lme4$messages, collapse = "; "), "\n")
  print(round(coef(summary(m))[, 1:2], 3))
  saveRDS(m, paste0("outputs/models/m4c_", optimiser, ".rds"))
}
