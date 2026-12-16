# 02_slopes.R
# Find a random-slope structure the data can support.
# The full condition slopes of m2 are replaced by slopes for force and cue (see 01_fit.R).
#   m3: force
#   m4: force + cue             <- the final model
#   m5: force + cue + force:cue
#   m6: force + force:cue
#
# Part of the analysis that builds on Oikonomou, Golcher & Alexiadou (2020), see 01_fit.R.
#
# Run from the repository root:  Rscript scripts/02_slopes.R

suppressMessages(library(lme4))

d  <- readRDS("outputs/models/d.rds")
m1 <- readRDS("outputs/models/m1.rds")

ctl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

fit <- function(random_part) {
  f <- as.formula(paste("eager ~ condition * group +", random_part, "+ (1 | item)"))
  m <- glmer(f, data = d, family = binomial, control = ctl)
  cat("\n==", random_part, "\n")
  cat("singular:", isSingular(m), "  AIC:", round(AIC(m), 1), "\n")
  cat("messages:", paste(m@optinfo$conv$lme4$messages, collapse = "; "), "\n")
  print(summary(m)$varcor)
  m
}

m3 <- fit("(1 + force | participant)")
m4 <- fit("(1 + force + cue | participant)")
m5 <- fit("(1 + force + cue + fc | participant)")
m6 <- fit("(1 + force + fc | participant)")

saveRDS(list(m3 = m3, m4 = m4, m5 = m5, m6 = m6), "outputs/models/mslopes.rds")

cat("\n== Model comparison\n")
print(anova(m1, m3, m4, m5))
print(anova(m3, m6, m5))
