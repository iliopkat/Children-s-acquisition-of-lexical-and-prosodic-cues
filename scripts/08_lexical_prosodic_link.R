# 08_lexical_prosodic_link.R
# Follow-up model: do children who distinguish boris (can) from prepi (must) also
# distinguish the Vnpa contour from the RMnpa contour?
#
# The model is fitted to the children's imperative trials. Each child's behaviour in the
# modal trials enters as two predictors:
#   lexdiff  eager choices after boris minus eager choices after prepi (the lexical distinction)
#   lexsum   mean number of eager choices in the modal trials, centred at 3 of 6
# The question is whether lexdiff changes the effect of contour.
#
# Run from the repository root:  Rscript scripts/08_lexical_prosodic_link.R

suppressMessages(library(lme4))
options(width = 200, digits = 4)

d <- read.csv("data/clean_ascii.csv", stringsAsFactors = FALSE)
d <- d[d$response %in% c("Want", "Not want") & d$group != "Adults", ]

d$eager       <- as.integer(d$response == "Want")
d$group       <- factor(d$group, levels = c("3-4", "4-5", "5-6"))
d$item        <- factor(d$trial_num)
d$participant <- factor(d$pid)

# Eager choices out of 6 for each child in each condition.
score <- tapply(d$eager, list(d$participant, d$condition), mean) * 6

imp <- d[d$condition %in% c("Vnpa", "RMnpa"), ]
child <- as.character(imp$participant)
imp$boris   <- score[child, "can"] - 3
imp$prepi   <- score[child, "must"] - 3
imp$lexdiff <- imp$boris - imp$prepi
imp$lexsum  <- (imp$boris + imp$prepi) / 2
imp$contour <- ifelse(imp$condition == "Vnpa", 0.5, -0.5)

cat("trials:", nrow(imp),
    " children:", nlevels(droplevels(imp$participant)),
    " items:", nlevels(droplevels(imp$item)), "\n")

ctl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

fit <- function(formula) {
  m <- glmer(as.formula(formula), data = imp, family = binomial, control = ctl)
  cat("\n==", formula, "\n")
  cat("   logLik", round(logLik(m), 2), " AIC", round(AIC(m), 1), " singular:", isSingular(m),
      " messages:", paste(m@optinfo$conv$lme4$messages, collapse = "; "), "\n")
  print(summary(m)$varcor)
  m
}

# Fixed effects as a table with odds ratios and Wald 95% intervals.
coef_table <- function(m, label) {
  tab <- as.data.frame(coef(summary(m)))
  names(tab) <- c("estimate", "SE", "z", "p")
  tab$OR    <- exp(tab$estimate)
  tab$OR.lo <- exp(tab$estimate - qnorm(0.975) * tab$SE)
  tab$OR.hi <- exp(tab$estimate + qnorm(0.975) * tab$SE)
  tab$model <- label
  tab$term  <- rownames(tab)
  print(round(tab[, 1:7], 4))
  tab
}

random <- "(1 | participant) + (1 | item)"

# A: baseline.  B: adds contour x lexical distinction.  C: one such slope per age group.
mA <- fit(paste("eager ~ contour * group + lexsum + lexdiff +", random))
mB <- fit(paste("eager ~ contour * group + lexsum + lexdiff + contour:lexdiff +", random))
tabB <- coef_table(mB, "B")
cat("\n== LRT contour x lexical distinction\n")
print(anova(mA, mB))

mC <- fit(paste("eager ~ contour * group + lexsum + lexdiff + contour:group:lexdiff +", random))
tabC <- coef_table(mC, "C")
cat("\n== LRT contour x lexical distinction x group\n")
print(anova(mB, mC))

# Robustness: model B with a by-child random slope for contour.
mB_slope <- fit("eager ~ contour * group + lexsum + lexdiff + contour:lexdiff + (1 + contour || participant) + (1 | item)")
tabB_slope <- coef_table(mB_slope, "B_slope")

# The four pairings: boris and prepi scores as predictors of each contour.
imp$cont <- factor(imp$condition, levels = c("RMnpa", "Vnpa"))
mP <- fit(paste("eager ~ cont * group + cont:boris + cont:prepi +", random))
tabP <- coef_table(mP, "P")

# One file with all coefficients. The figure scripts also need the random-intercept SDs of model C.
out <- rbind(tabB, tabC, tabB_slope, tabP)
out$sd_participant <- NA
out$sd_item <- NA
out$sd_participant[out$model == "C"] <- attr(VarCorr(mC)$participant, "stddev")
out$sd_item[out$model == "C"]        <- attr(VarCorr(mC)$item, "stddev")

dir.create("outputs/link_model", recursive = TRUE, showWarnings = FALSE)
columns <- c("model", "term", "estimate", "SE", "z", "p", "OR", "OR.lo", "OR.hi", "sd_participant", "sd_item")
write.csv(out[, columns], "outputs/link_model/08_lexical_prosodic_link_coefficients.csv", row.names = FALSE)

cat("\n")
print(sessionInfo())
