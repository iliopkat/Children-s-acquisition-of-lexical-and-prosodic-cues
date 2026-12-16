# 06_export_emm.R
# Export two tables from the final model: the estimated marginal means on the logit
# scale, with confidence limits and comparison arrows, and the Tukey-adjusted pairwise
# comparisons within each group.
#
# Part of the analysis that builds on Oikonomou, Golcher & Alexiadou (2020), see 01_fit.R.
#
# Run from the repository root:  Rscript scripts/06_export_emm.R

suppressMessages({
  library(lme4)
  library(emmeans)
})

m4 <- readRDS("outputs/models/mslopes.rds")$m4
em <- emmeans(m4, ~ condition | group)

arrows <- as.data.frame(plot(em, comparisons = TRUE, plotit = FALSE))
write.csv(arrows, "outputs/main_model/emm_logit_with_arrows.csv", row.names = FALSE)

pairwise <- as.data.frame(pairs(em, adjust = "tukey"))
write.csv(pairwise, "outputs/main_model/emm_pairs_within_group_tukey.csv", row.names = FALSE)

print(arrows)
print(pairwise)
