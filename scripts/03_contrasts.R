# 03_contrasts.R
# Tests and contrasts reported in the paper.
#   - likelihood-ratio test of the condition x group interaction
#   - four tables of contrasts (A to D, see below) for three models:
#       final          m4, all four groups                -> outputs/main_model/
#       interceptonly  m1, random intercepts only         -> outputs/sensitivity/
#       childrenonly   m4 refitted without the adults     -> outputs/sensitivity/
#
# Part of the analysis that builds on Oikonomou, Golcher & Alexiadou (2020), see 01_fit.R.
#
# Run from the repository root:  Rscript scripts/03_contrasts.R

suppressMessages({
  library(lme4)
  library(emmeans)
})

d  <- readRDS("outputs/models/d.rds")
m1 <- readRDS("outputs/models/m1.rds")
m4 <- readRDS("outputs/models/mslopes.rds")$m4

dir.create("outputs/main_model", recursive = TRUE, showWarnings = FALSE)
dir.create("outputs/sensitivity", recursive = TRUE, showWarnings = FALSE)

nlopt <- function(maxeval) glmerControl(optimizer = "nloptwrap", optCtrl = list(maxeval = maxeval))


# ---- Condition x group interaction, final model

m4_no_interaction <- update(m4, . ~ . - condition:group, control = nlopt(1e5))
cat("messages (model without the interaction):",
    paste(m4_no_interaction@optinfo$conv$lme4$messages, collapse = "; "), "\n")
cat("== LRT condition x group (final model)\n")
print(anova(m4_no_interaction, m4))


# ---- The same model for the children only

dc <- droplevels(d[d$group != "Adults", ])
m4c <- glmer(eager ~ condition * group + (1 + force + cue | participant) + (1 | item),
             data = dc, family = binomial, control = nlopt(2e5))
cat("\nchildren only: singular", isSingular(m4c), "\n")
print(summary(m4c)$varcor)

m4c_no_interaction <- update(m4c, . ~ . - condition:group)
cat("messages (children only):", paste(m4c@optinfo$conv$lme4$messages, collapse = "; "),
    "| without the interaction:", paste(m4c_no_interaction@optinfo$conv$lme4$messages, collapse = "; "), "\n")
cat("== LRT condition x group (children only)\n")
print(anova(m4c_no_interaction, m4c))
saveRDS(m4c, "outputs/models/m4c.rds")


# ---- Contrast tables

# Contrasts over the four conditions, in the order can, must, Vnpa, RMnpa.
distinction <- list(
  "lexical: can vs must"               = c(1, -1,  0,  0),
  "prosodic: Vnpa vs RMnpa"            = c(0,  0,  1, -1),
  "lexical minus prosodic distinction" = c(1, -1, -1,  1)
)

# Contrasts over the age groups, with and without the adults.
groups_all <- list(
  "3-4 vs 4-5"    = c(-1,  1,  0, 0),
  "4-5 vs 5-6"    = c( 0, -1,  1, 0),
  "5-6 vs Adults" = c( 0,  0, -1, 1),
  "3-4 vs Adults" = c(-1,  0,  0, 1),
  "4-5 vs Adults" = c( 0, -1,  0, 1),
  "3-4 vs 5-6"    = c(-1,  0,  1, 0)
)
groups_children <- list(
  "3-4 vs 4-5" = c(-1,  1, 0),
  "4-5 vs 5-6" = c( 0, -1, 1),
  "3-4 vs 5-6" = c(-1,  0, 1)
)

contrast_tables <- function(model, name, folder) {
  path <- function(table) file.path(folder, paste0(name, "_", table, ".csv"))
  em <- emmeans(model, ~ condition * group)

  # A: each condition in each group against chance (50%)
  cells <- as.data.frame(summary(em, type = "response", infer = c(TRUE, TRUE), adjust = "none"))
  cells$p.holm <- p.adjust(cells$p.value, "holm")
  write.csv(cells, path("A_cells_vs_chance"), row.names = FALSE)

  # B: the lexical and the prosodic distinction within each group.
  #    Holm correction separately for the two distinctions and for their difference.
  B <- contrast(emmeans(model, ~ condition | group), distinction, adjust = "none")
  B <- as.data.frame(summary(B, infer = c(TRUE, TRUE)))
  B$OR     <- exp(B$estimate)
  B$OR.lo  <- exp(B$asymp.LCL)
  B$OR.hi  <- exp(B$asymp.UCL)
  B$family <- ifelse(grepl("minus", B$contrast), "lex-vs-pros", "distinction")
  B$p.holm <- ave(B$p.value, B$family, FUN = function(p) p.adjust(p, "holm"))
  write.csv(B, path("B_force_distinction_within_group"), row.names = FALSE)

  # C: differences between age groups within each condition
  group_contrasts <- if (nlevels(model@frame$group) == 4) groups_all else groups_children
  C <- contrast(emmeans(model, ~ group | condition), group_contrasts, adjust = "none")
  C <- as.data.frame(summary(C, infer = c(TRUE, TRUE)))
  C$OR     <- exp(C$estimate)
  C$OR.lo  <- exp(C$asymp.LCL)
  C$OR.hi  <- exp(C$asymp.UCL)
  C$p.holm <- p.adjust(C$p.value, "holm")
  write.csv(C, path("C_group_comparisons_by_condition"), row.names = FALSE)

  # D: does a distinction change from one group to the next?
  D <- contrast(em, interaction = list(condition = distinction[1:2], group = group_contrasts), adjust = "none")
  D <- as.data.frame(summary(D, infer = c(TRUE, TRUE)))
  D$ratio.of.OR <- exp(D$estimate)
  D$p.holm      <- p.adjust(D$p.value, "holm")
  write.csv(D, path("D_change_in_distinction_between_groups"), row.names = FALSE)

  list(cells = cells, B = B, C = C, D = D)
}

final          <- contrast_tables(m4,  "final",         "outputs/main_model")
intercept_only <- contrast_tables(m1,  "interceptonly", "outputs/sensitivity")
children_only  <- contrast_tables(m4c, "childrenonly",  "outputs/sensitivity")

saveRDS(list(final = final, intercept_only = intercept_only, children_only = children_only),
        "outputs/models/results.rds")


# ---- Print the final model

options(width = 200, digits = 3)
cat("\n== Fixed effects, final model\n")
print(round(coef(summary(m4)), 3))
cat("\n== A, final model\n")
print(final$cells)
cat("\n== B, final model\n")
print(final$B[, c("contrast", "group", "estimate", "SE", "OR", "OR.lo", "OR.hi", "z.ratio", "p.value", "p.holm")])
cat("\n== C, final model\n")
print(final$C[, c("contrast", "condition", "estimate", "SE", "OR", "z.ratio", "p.value", "p.holm")])
cat("\n== D, final model\n")
print(final$D[, c("condition_custom", "group_custom", "estimate", "SE", "z.ratio", "p.value", "ratio.of.OR", "p.holm")])
