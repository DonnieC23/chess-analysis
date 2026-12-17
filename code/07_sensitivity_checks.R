# Reproduce the additional baseline-adjusted models and loss-to-follow-up checks.
# Run from the repository root: Rscript code/07_sensitivity_checks.R
library(nlme)
library(geepack)

trial <- read.csv("data/derived/analysis_dataset.csv")
stopifnot(!anyNA(trial$pop_itt))
itt <- subset(trial, pop_itt)
stopifnot(!anyNA(itt[c("subjid", "site", "arm")]), !anyDuplicated(itt$subjid),
          setequal(itt$arm, c("Control", "Intervention")))
itt$arm <- factor(itt$arm, levels = c("Control", "Intervention"))
itt <- itt[order(itt$site), ]
site_arms <- unique(itt[c("site", "arm")])
stopifnot(!anyDuplicated(site_arms$site))
itt$missing_followup <- as.integer(is.na(itt$night_sbp_12) | is.na(itt$day_sbp_12))

# Use the paired analysis set for all three fits, with the corresponding
# baseline outcome and the five characteristics flagged during baseline review.
paired_bp <- c("night_sbp_0", "day_sbp_0", "night_sbp_12", "day_sbp_12")
paired <- itt[complete.cases(itt[paired_bp]), ]
paired$gap0 <- paired$night_sbp_0 - paired$day_sbp_0
paired$gap12 <- paired$night_sbp_12 - paired$day_sbp_12

adjusted_effect <- function(outcome, baseline) {
  model <- reformulate(c("arm", baseline, "office_sbp_0", "hr_0",
                         "factor(gender)", "factor(edugp)", "factor(acti)"),
                       response = outcome)
  fit <- lme(model, random = ~1 | site, data = paired,
             method = "REML", na.action = na.fail)
  ci <- intervals(fit, which = "fixed")$fixed["armIntervention", ]
  c(estimate = ci[["est."]], lower = ci[["lower"]], upper = ci[["upper"]])
}

cat("Five-covariate sensitivity analysis (CHESS minus usual care, mmHg)\n")
print(rbind(Nighttime = adjusted_effect("night_sbp_12", "night_sbp_0"),
            Daytime = adjusted_effect("day_sbp_12", "day_sbp_0"),
            "Night minus day" = adjusted_effect("gap12", "gap0")))

# Missing either month-12 measure is the binary outcome among all randomized
# participants. The standard error is the GEE sandwich standard error.
flow <- with(itt, table(arm, factor(missing_followup, levels = c(0, 1))))
cat("\nLoss to follow-up by randomized arm\n")
print(cbind(randomized = rowSums(flow), missing = flow[, "1"],
            percent_missing = 100 * prop.table(flow, 1)[, "1"]))

missing_gee <- geeglm(missing_followup ~ arm, id = site, data = itt,
                      family = binomial(), corstr = "exchangeable", std.err = "san.se")
stopifnot(missing_gee$geese$error == 0)
log_or <- coef(missing_gee)[["armIntervention"]]
se <- sqrt(vcov(missing_gee)["armIntervention", "armIntervention"])
level <- qnorm(0.975)
cat("\nExchangeable logistic GEE (CHESS versus usual care)\n")
print(c(odds_ratio = exp(log_or), lower = exp(log_or - level * se),
        upper = exp(log_or + level * se), p = 2 * pnorm(-abs(log_or / se))))

# Exact two-sided permutation test for the difference in participant loss rates.
# Count assignments of whole centers by CHESS center count, participant total,
# and loss total, retaining the observed number of centers assigned to CHESS.
center_permutation <- function(center, chess) {
  n <- center$participants
  m <- center$losses
  G <- length(n)
  K <- sum(chess)
  N <- sum(as.double(n))
  M <- sum(as.double(m))
  observed_n <- sum(n[chess])
  observed_m <- sum(m[chess])
  max_n <- sum(sort(n, decreasing = TRUE)[seq_len(K)])
  counts <- array(0, dim = c(max_n + 1L, M + 1L, K + 1L))
  counts[1L, 1L, 1L] <- 1

  # For each center, add the assignments that include it. Descending center
  # counts ensure an assignment cannot include the same center twice.
  for (i in seq_len(G)) {
    from_n <- seq_len(max_n + 1L - n[i])
    from_m <- seq_len(M + 1L - m[i])
    to_n <- from_n + n[i]
    to_m <- from_m + m[i]
    for (k in seq.int(min(i, K), 1L)) {
      counts[to_n, to_m, k + 1L] <- counts[to_n, to_m, k + 1L] + counts[from_n, from_m, k]
    }
  }

  assignments <- counts[, , K + 1L]
  totals <- which(assignments > 0, arr.ind = TRUE)
  chess_n <- totals[, 1L] - 1L
  chess_m <- totals[, 2L] - 1L
  weights <- assignments[totals]
  stopifnot(isTRUE(all.equal(sum(weights), choose(G, K))))

  # Cross-multiply the rate differences so assignments tied with the observed
  # statistic enter the two-sided tail without floating-point tie handling.
  rate_numerator <- abs(N * chess_m - M * chess_n)
  observed_numerator <- abs(N * observed_m - M * observed_n)
  as_extreme <- rate_numerator * observed_n * (N - observed_n) >=
                observed_numerator * chess_n * (N - chess_n)
  c(loss_rate_difference = observed_m / observed_n - (M - observed_m) / (N - observed_n),
    p = sum(weights[as_extreme]) / sum(weights))
}

center <- aggregate(cbind(participants = rep.int(1L, nrow(itt)), losses = itt$missing_followup),
                    by = list(site = itt$site, arm = itt$arm), FUN = sum)
cat("\nExact center-level permutation test (CHESS minus usual care)\n")
print(center_permutation(center, center$arm == "Intervention"))
