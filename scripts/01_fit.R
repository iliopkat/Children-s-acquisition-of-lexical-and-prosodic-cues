# 01_fit.R
# Prepare the trial data and fit the first two models.
#   m1: random intercepts for participants and items
#   m2: m1 plus by-participant random slopes for condition
#
# The analysis in scripts 01 to 07 builds on Felix Golcher's analysis in
# Oikonomou, D., Golcher, F. & Alexiadou, A. (2020). Quantifier scope and information
# structure in Greek. Glossa: a journal of general linguistics 5(1): 81.
# https://doi.org/10.5334/gjgl.1183
#
# Run from the repository root:  Rscript scripts/01_fit.R

suppressMessages(library(lme4))

dir.create("outputs/models", recursive = TRUE, showWarnings = FALSE)

d <- read.csv("data/clean_ascii.csv", stringsAsFactors = FALSE)
d$group <- factor(d$group, levels = c("3-4", "4-5", "5-6", "Adults"))

cat("Trials in the data file:", nrow(d), "\n")
print(table(d$group, d$response))

# Each item should appear in one condition only.
cat("\nItems by condition:\n")
print(table(d$trial_num, d$condition))

# "Uncertain" responses are left out of the models.
d <- d[d$response %in% c("Want", "Not want"), ]

d$eager       <- as.integer(d$response == "Want")   # 1 = chose the eager character
d$condition   <- factor(d$condition, levels = c("can", "must", "Vnpa", "RMnpa"))
d$item        <- factor(d$trial_num)
d$participant <- factor(d$pid)

# Two contrast-coded predictors, used for the random slopes in 02_slopes.R:
#   force: permission-type (can, Vnpa) against obligation-type (must, RMnpa)
#   cue:   lexical (can, must) against prosodic (Vnpa, RMnpa)
d$force <- ifelse(d$condition %in% c("can", "Vnpa"), 0.5, -0.5)
d$cue   <- ifelse(d$condition %in% c("can", "must"), 0.5, -0.5)
d$fc    <- d$force * d$cue * 2

cat("\nAnalysed trials:", nrow(d),
    " participants:", nlevels(d$participant),
    " items:", nlevels(d$item), "\n")
cat("Participants per group:\n")
print(tapply(d$participant, d$group, function(x) length(unique(x))))

saveRDS(d, "outputs/models/d.rds")

ctl <- glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

m1 <- glmer(eager ~ condition * group + (1 | participant) + (1 | item),
            data = d, family = binomial, control = ctl)
cat("\n== m1: random intercepts\n")
print(summary(m1)$varcor)
cat("singular:", isSingular(m1), "\n")
print(m1@optinfo$conv$lme4$messages)
saveRDS(m1, "outputs/models/m1.rds")

m2 <- glmer(eager ~ condition * group + (1 + condition | participant) + (1 | item),
            data = d, family = binomial, control = ctl)
cat("\n== m2: by-participant slopes for condition\n")
print(summary(m2)$varcor)
cat("singular:", isSingular(m2), "\n")
print(m2@optinfo$conv$lme4$messages)
saveRDS(m2, "outputs/models/m2.rds")

cat("\n== m1 against m2\n")
print(anova(m1, m2))
