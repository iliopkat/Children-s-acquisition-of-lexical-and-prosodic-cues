# 04_sens.R
# Sensitivity check: print the main contrasts for the intercept-only model and for the
# children-only model, to compare with the final model.
#
# Part of the analysis that builds on Oikonomou, Golcher & Alexiadou (2020), see 01_fit.R.
#
# Run from the repository root:  Rscript scripts/04_sens.R

options(width = 220, digits = 3)

results <- readRDS("outputs/models/results.rds")
child_comparisons <- c("3-4 vs 4-5", "4-5 vs 5-6", "3-4 vs 5-6")

show <- function(x) {
  cat("B: distinctions within group\n")
  print(x$B[, c("contrast", "group", "OR", "z.ratio", "p.value", "p.holm")], row.names = FALSE)

  cat("C: group comparisons among the children\n")
  print(x$C[x$C$contrast %in% child_comparisons,
            c("contrast", "condition", "OR", "z.ratio", "p.value", "p.holm")], row.names = FALSE)

  cat("D: change in distinction between groups\n")
  print(x$D[x$D$group_custom %in% child_comparisons,
            c("condition_custom", "group_custom", "estimate", "SE", "z.ratio", "p.value", "ratio.of.OR", "p.holm")],
        row.names = FALSE)

  cat("A: cells against chance\n")
  print(x$cells[, c("condition", "group", "prob", "asymp.LCL", "asymp.UCL", "p.value", "p.holm")], row.names = FALSE)
}

cat("######## Intercept-only model\n")
show(results$intercept_only)
cat("######## Children-only model\n")
show(results$children_only)
