# From the project root: Rscript code/06_secondary_subgroups.R
# Input produced by code/01_data_prep_2.Rmd (same file as 05_primary_day_night.R).
#
# Purpose: secondary / exploratory analyses from the proposal, using the SAME
# model as the primary analysis (baseline-adjusted, random intercept for center,
# plus cluster-robust GEE-style sensitivity):
#   A. Daytime SBP at 12 months, overall treatment effect (secondary outcome)
#   B. Effect modification by diabetes status (dm) and by age group
#      for nighttime SBP (exploratory), and for daytime SBP (exploratory)
#
# Outcome model (primary):   y12 ~ arm + y0,                 random = ~1 | site
# Interaction model (here):  y12 ~ arm * modifier + y0,      random = ~1 | site
#
# All results here are EXPLORATORY: no multiplicity adjustment is applied.

suppressPackageStartupMessages({
  library(nlme)
  library(ggplot2)
})

# ---- 1. Load and check (same contract as the primary script) ---------------
d <- read.csv("data/derived/analysis_dataset.csv", stringsAsFactors = FALSE)
stopifnot(!anyNA(d[c("subjid", "arm", "site", "pop_night_cc", "pop_itt")]),
          !anyDuplicated(d$subjid),
          setequal(d$arm, c("Control", "Intervention")),
          all(tapply(d$arm, d$site, function(x) length(unique(x))) == 1),
          all(d$pop_night_cc == (d$pop_itt & complete.cases(d[c("night_sbp_0", "night_sbp_12")]))))

d$arm  <- factor(d$arm, levels = c("Control", "Intervention"))
d$site <- factor(d$site)
d$dm   <- factor(d$dm, levels = c("No", "Yes"))
# age_group levels are NOT documented in the Dryad README. They are kept as the
# provided codes (sorted). CONFIRM the labels, then relabel here if needed, e.g.
# d$age_group <- factor(d$age_group, levels = c(1, 2), labels = c("<65", ">=65"))
d$age_group <- factor(d$age_group)

dir.create("output/tables",  recursive = TRUE, showWarnings = FALSE)
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

# ---- 2. Helpers ------------------------------------------------------------

# CR1 cluster-robust covariance for a Gaussian identity-link GEE with working
# independence (= OLS point estimates), identical to the primary script.
cr1_vcov <- function(fit, cluster) {
  X      <- model.matrix(fit)
  scores <- rowsum(X * residuals(fit), cluster)
  bread  <- solve(crossprod(X))
  G <- nrow(scores); N <- nrow(X)
  corr <- G / (G - 1) * (N - 1) / (N - ncol(X))
  corr * bread %*% crossprod(scores) %*% bread
}

# Wald F test that all arm:modifier coefficients are zero.
# Denominator df = (number of centers - 2): conservative for a within-center
# modifier, appropriate for the cluster-level treatment contrast.
wald_interaction <- function(beta, V, df2) {
  idx <- grep(":", names(beta), fixed = TRUE)
  q   <- length(idx)
  Fst <- as.numeric(t(beta[idx]) %*% solve(V[idx, idx, drop = FALSE]) %*% beta[idx]) / q
  c(F = Fst, df1 = q, df2 = df2, p = pf(Fst, q, df2, lower.tail = FALSE))
}

# Treatment effect (Intervention - Control) within each modifier level, as a
# linear combination of the fitted coefficients, with t-based 95% CI.
subgroup_effects <- function(beta, V, df, a, form) {
  rhs <- delete.response(terms(form))
  do.call(rbind, lapply(levels(a$mod), function(l) {
    nd <- data.frame(arm = factor(c("Control", "Intervention"), levels = levels(a$arm)),
                     mod = factor(l, levels = levels(a$mod)),
                     y0  = mean(a$y0))
    X <- model.matrix(rhs, nd)
    L <- (X[2, ] - X[1, ])[names(beta)]
    est <- sum(L * beta)
    se  <- sqrt(as.numeric(t(L) %*% V %*% L))
    m   <- qt(.975, df) * se
    data.frame(subgroup = l, estimate = est, lower = est - m, upper = est + m,
               p = 2 * pt(-abs(est / se), df), stringsAsFactors = FALSE)
  }))
}

tidy_row <- function(x, outcome, modifier, method) {
  cbind(outcome = outcome, modifier = modifier, method = method, x)
}

# ---- 3. A. Secondary outcome: daytime SBP, overall effect -----------------
day_a <- droplevels(d[d$pop_day_cc, ])
cat("\n===== A. Daytime SBP at 12 months (secondary), overall effect =====\n")
print(with(day_a, table(arm)))
print(with(unique(day_a[c("arm", "site")]), table(arm)))

day_fit <- lme(day_sbp_12 ~ arm + day_sbp_0, random = ~ 1 | site,
               data = day_a, method = "REML")
print(summary(day_fit)$tTable)
print(nlme::intervals(day_fit, which = "fixed")$fixed)
vd <- as.numeric(VarCorr(day_fit)[, "Variance"])
print(c(center_variance = vd[1], residual_variance = vd[2], ICC = vd[1] / sum(vd)))

day_gee <- lm(day_sbp_12 ~ arm + day_sbp_0, data = day_a)
Vd <- cr1_vcov(day_gee, day_a$site); Gd <- nlevels(day_a$site)
bd <- unname(coef(day_gee)["armIntervention"])
sed <- sqrt(Vd["armIntervention", "armIntervention"])
md <- qt(.975, Gd - 1) * sed
print(c(GEE_difference = bd, lower = bd - md, upper = bd + md,
        p = 2 * pt(-abs(bd / sed), Gd - 1)))

# ---- 4. B. Effect modification (exploratory) -------------------------------
outcomes <- list(
  list(name = "Nighttime SBP", y12 = "night_sbp_12", y0 = "night_sbp_0", pop = "pop_night_cc"),
  list(name = "Daytime SBP",   y12 = "day_sbp_12",   y0 = "day_sbp_0",   pop = "pop_day_cc")
)
modifiers <- list(dm = "Diabetes", age_group = "Age group")

sub_out <- list(); int_out <- list(); cell_out <- list()

for (o in outcomes) {
  for (mv in names(modifiers)) {
    a <- d[d[[o$pop]] & !is.na(d[[mv]]), ]
    a$y12 <- a[[o$y12]]; a$y0 <- a[[o$y0]]; a$mod <- a[[mv]]
    a <- droplevels(a)
    ml <- modifiers[[mv]]
    cat("\n===== B.", o$name, "x", ml, "=====\n")
    
    # Cell counts: participants and centers per arm x subgroup
    cells <- as.data.frame(table(arm = a$arm, subgroup = a$mod))
    cells$centers <- mapply(function(ar, sg) nlevels(droplevels(a$site[a$arm == ar & a$mod == sg])),
                            cells$arm, cells$subgroup)
    print(cells)
    cell_out[[length(cell_out) + 1]] <- cbind(outcome = o$name, modifier = ml, cells)
    if (nlevels(a$mod) < 2 || any(cells$Freq == 0)) {
      cat("Skipped: fewer than 2 subgroup levels or an empty arm x subgroup cell.\n"); next
    }
    
    G  <- nlevels(a$site)
    f0 <- y12 ~ arm + mod + y0
    f1 <- y12 ~ arm * mod + y0
    
    # (i) Mixed model: random intercept for center (primary-model method)
    fit1 <- lme(f1, random = ~ 1 | site, data = a, method = "REML")
    b1 <- fixef(fit1); V1 <- vcov(fit1)
    sub1 <- subgroup_effects(b1, V1, G - 2, a, f1)
    int1 <- wald_interaction(b1, V1, G - 2)
    # Likelihood-ratio test (ML fits) as a cross-check on the Wald F test
    m0 <- lme(f0, random = ~ 1 | site, data = a, method = "ML")
    m1 <- lme(f1, random = ~ 1 | site, data = a, method = "ML")
    lrt <- anova(m0, m1)
    
    # (ii) GEE-style sensitivity: OLS + CR1 cluster-robust covariance
    fit2 <- lm(f1, data = a)
    b2 <- coef(fit2); V2 <- cr1_vcov(fit2, a$site)
    sub2 <- subgroup_effects(b2, V2, G - 1, a, f1)
    int2 <- wald_interaction(b2, V2, G - 1)
    
    cat("\nMixed model, treatment effect within each subgroup:\n"); print(sub1)
    cat("Mixed model interaction Wald F:\n"); print(int1)
    cat("Mixed model interaction LRT p:", lrt$`p-value`[2], "\n")
    cat("\nCluster-robust (GEE-style), treatment effect within each subgroup:\n"); print(sub2)
    cat("Cluster-robust interaction Wald F:\n"); print(int2)
    
    n_sub <- as.integer(table(a$mod)[sub1$subgroup])
    sub_out[[length(sub_out) + 1]] <- tidy_row(cbind(sub1, n = n_sub), o$name, ml, "Mixed model")
    sub_out[[length(sub_out) + 1]] <- tidy_row(cbind(sub2, n = n_sub), o$name, ml, "Cluster-robust GEE")
    int_out[[length(int_out) + 1]] <- data.frame(
      outcome = o$name, modifier = ml,
      mixed_F = int1[["F"]], mixed_df1 = int1[["df1"]], mixed_df2 = int1[["df2"]],
      mixed_p = int1[["p"]], mixed_LRT_p = lrt$`p-value`[2],
      gee_F = int2[["F"]], gee_p = int2[["p"]])
  }
}

sub_tab  <- do.call(rbind, sub_out)
int_tab  <- do.call(rbind, int_out)
cell_tab <- do.call(rbind, cell_out)

# ---- 5. Save tables and forest plot ---------------------------------------
write.csv(sub_tab,  "output/tables/secondary_subgroup_effects.csv",  row.names = FALSE)
write.csv(int_tab,  "output/tables/secondary_interaction_tests.csv", row.names = FALSE)
write.csv(cell_tab, "output/tables/secondary_subgroup_cell_counts.csv", row.names = FALSE)

cat("\n===== Interaction tests (all) =====\n"); print(int_tab, digits = 3)

pl <- sub_tab[sub_tab$method == "Mixed model", ]
pl$label <- paste0(pl$modifier, ": ", pl$subgroup, " (n=", pl$n, ")")
pl$label <- factor(pl$label, levels = rev(unique(pl$label)))

fig <- ggplot(pl, aes(x = estimate, y = label)) +
  geom_vline(xintercept = 0, linetype = 2, colour = "grey40") +
  geom_pointrange(aes(xmin = lower, xmax = upper)) +
  facet_wrap(~ outcome, ncol = 1, scales = "free_y") +
  labs(x = "Intervention minus control, adjusted mean difference in 12-month SBP (mmHg)",
       y = NULL,
       title = "Treatment effect by subgroup (exploratory)",
       subtitle = "Mixed model with center random intercept, adjusted for baseline; 95% CI") +
  theme_bw()
ggsave("output/figures/secondary_subgroup_forest.png", fig, width = 8, height = 6, dpi = 150)

# Wide presentation version of the same subgroup estimates as report Figure 3.
night <- subset(pl, outcome == "Nighttime SBP")
day <- subset(pl, outcome == "Daytime SBP")
stopifnot(identical(night$subgroup, day$subgroup), nrow(night) == 7)
wide <- rbind(night, day)
estimate <- round(wide$estimate, 2)
ci <- round(cbind(wide$lower, wide$upper), 2)
labels <- ifelse(night$modifier == "Diabetes",
                 paste0("Diabetes: ", night$subgroup),
                 paste("Age", sub("-", "\u2013", night$subgroup, fixed = TRUE)))
png("output/figures/secondary_subgroup_forest_wide.png", width = 2100, height = 820,
    res = 175, bg = "white")
layout(matrix(c(1, 2), nrow = 1), widths = c(1.24, 1))
par(oma = c(2.6, 0.2, 0.3, 0.3), family = "sans")
for (panel in 1:2) {
  idx <- if (panel == 1) 1:7 else 8:14
  par(mar = c(1.8, if (panel == 1) 6.8 else 0.8, 2.3, 0.7))
  y <- c(7.4, 6.4, 5, 4, 3, 2, 1)
  plot.new()
  plot.window(xlim = c(-17, 3), ylim = c(0.5, 8), xaxs = "i", yaxs = "i")
  abline(v = c(-15,-10,-5), col = "grey90")
  abline(v = 0, lty = 2, col = "grey40")
  segments(ci[idx,1], y, ci[idx,2], y, lwd = 2, col = "#254b70")
  points(estimate[idx], y, pch = 19, cex = 1.2, col = "#254b70")
  axis(1, at = c(-15,-10,-5,0), tck = -0.025, mgp = c(2,0.35,0))
  if (panel == 1) axis(2, at = y, labels = labels, las = 1, tick = FALSE,
                       mgp = c(3,0.35,0))
  title(c("Nighttime SBP", "Daytime SBP")[panel], line = 0.5)
}
mtext("Adjusted CHESS minus usual-care difference (mmHg), with 95% CI",
      side = 1, outer = TRUE, line = 0.55)
invisible(dev.off())
