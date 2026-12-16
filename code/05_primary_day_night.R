# STAT 509: primary day-night analysis, supporting models and sensitivity checks.
# Run from the project root: Rscript code/05_primary_day_night.R
# Prints the primary, supporting and sensitivity estimates and writes
# output/figures/day_night_effects.png and output/figures/leave_one_center_out.png.
library(nlme)
library(mice)
d <- read.csv("data/derived/analysis_dataset.csv")
vars <- c("night_sbp_0", "day_sbp_0", "night_sbp_12", "day_sbp_12")
stopifnot(!anyNA(d[c("subjid", "site", "arm", "pop_itt", "pop_night_cc", "pop_day_cc")]),
          !anyDuplicated(d$subjid), setequal(d$arm, c("Control", "Intervention")),
          all(tapply(d$arm, d$site, function(x) length(unique(x))) == 1),
          all((d$pop_night_cc & d$pop_day_cc) == (d$pop_itt & complete.cases(d[vars]))))
a <- subset(d, pop_night_cc & pop_day_cc)
a$arm <- factor(a$arm, levels = c("Control", "Intervention"))
a$site <- factor(a$site)
a$gap0 <- a$night_sbp_0 - a$day_sbp_0
a$gap12 <- a$night_sbp_12 - a$day_sbp_12
fit_model <- function(formula, data = a) {
  lme(formula, random = ~1 | site, data = data, method = "REML", na.action = na.fail)
}
effect <- function(fit) {
  ci <- intervals(fit, which = "fixed")$fixed["armIntervention", ]
  c(estimate = unname(ci["est."]), lower = unname(ci["lower"]),
    upper = unname(ci["upper"]), p = summary(fit)$tTable["armIntervention", "p-value"])
}
primary <- fit_model(gap12 ~ arm + gap0)
effects <- rbind("Night minus day" = effect(primary),
                 "Nighttime" = effect(fit_model(night_sbp_12 ~ arm + night_sbp_0)),
                 "Daytime" = effect(fit_model(day_sbp_12 ~ arm + day_sbp_0)))
print(effects)
print(with(subset(d, pop_itt), table(arm, paired = pop_night_cc & pop_day_cc)))
print(table(unique(a[c("site","arm")])$arm))
v <- as.numeric(VarCorr(primary)[, "Variance"])
print(c(center_variance = v[1], residual_variance = v[2], ICC = v[1]/sum(v)))

# Working-independence Gaussian GEE: center-aggregated scores and CR1 correction.
gee <- lm(gap12 ~ arm + gap0, data = a)
X <- model.matrix(gee)
scores <- rowsum(X * residuals(gee), a$site)
bread <- solve(crossprod(X))
G <- nrow(scores)
N <- nrow(X)
V <- G/(G-1) * (N-1)/(N-ncol(X)) * bread %*% crossprod(scores) %*% bread
b <- unname(coef(gee)["armIntervention"])
se <- sqrt(V["armIntervention","armIntervention"])
width <- qt(.975, G-1)*se
print(c(GEE = b, lower = b-width, upper = b+width, p = 2*pt(-abs(b/se), G-1)))

# Check center influence, linearity of baseline adjustment and residual spread.
omit_site <- sapply(levels(a$site), function(id) {
  fixef(fit_model(gap12 ~ arm + gap0, droplevels(a[a$site != id, ])))["armIntervention"]
})
print(range(omit_site))
print(summary(fit_model(gap12 ~ arm + gap0 + I(gap0^2)))$tTable["I(gap0^2)", ])
print(tapply(resid(primary, type = "normalized"), a$arm, sd))

# Missing month-12 gaps (Appendix B): refit the primary model to all randomized
# participants after filling each missing gap with its fitted prediction, shifted
# by -5, 0 or +5 mmHg for CHESS and the opposite amount for usual care.
itt <- subset(d, pop_itt)
itt$arm <- factor(itt$arm, levels = levels(a$arm))
itt$site <- factor(itt$site, levels = levels(a$site))
itt$gap0 <- itt$night_sbp_0 - itt$day_sbp_0
itt$gap12 <- itt$night_sbp_12 - itt$day_sbp_12
miss <- is.na(itt$gap12)
stopifnot(sum(miss) == nrow(itt) - nrow(a), !anyNA(itt$gap0))
pred <- predict(primary, newdata = itt[miss, ], level = 1)
scenarios <- sapply(c(-5, 0, 5), function(shift) {
  filled <- itt
  filled$gap12[miss] <- pred + shift * ifelse(itt$arm[miss] == "Intervention", 1, -1)
  fixef(fit_model(gap12 ~ arm + gap0, filled))[["armIntervention"]]
})
names(scenarios) <- c("CHESS -5 / usual +5", "prediction", "CHESS +5 / usual -5")
print(c(n_itt = nrow(itt), n_missing = sum(miss)))
print(scenarios)
# Multiple imputation of missing month-12 night and day SBP (ITT, 50 imputations).
# Imputed separately by arm; site enters as a predictor to respect clustering.
mi_vars <- c("night_sbp_12", "day_sbp_12", "night_sbp_0", "day_sbp_0",
             "dm", "age_group", "site")
mi_dat <- itt[mi_vars]
mi_dat$site <- factor(as.character(itt$site))
mi_dat$dm <- factor(mi_dat$dm)
mi_dat$age_group <- factor(mi_dat$age_group)
stopifnot(!anyNA(mi_dat[c("night_sbp_0", "day_sbp_0", "dm", "age_group", "site")]))
M <- 50
imp <- lapply(split(mi_dat, itt$arm), function(x)
  mice(droplevels(x), m = M, seed = 20261216, printFlag = FALSE,
       method = c("norm", "norm", rep("", 5))))
mi_fit <- sapply(seq_len(M), function(k) {
  z <- do.call(rbind, lapply(names(imp), function(g)
    cbind(complete(imp[[g]], k), arm = g)))
  z$arm <- factor(z$arm, levels = c("Control", "Intervention"))
  z$gap0 <- z$night_sbp_0 - z$day_sbp_0
  z$gap12 <- z$night_sbp_12 - z$day_sbp_12
  f <- fit_model(gap12 ~ arm + gap0, z)
  c(est = fixef(f)[["armIntervention"]], var = vcov(f)["armIntervention", "armIntervention"])
})
q <- mean(mi_fit["est", ])
se_mi <- sqrt(mean(mi_fit["var", ]) + (1 + 1/M) * var(mi_fit["est", ]))
w <- qt(.975, nlevels(a$site) - 2) * se_mi
mi_result <- c(estimate = q, lower = q - w, upper = q + w,
               p = 2 * pt(-abs(q / se_mi), nlevels(a$site) - 2))
print(rbind("Complete case" = effects["Night minus day", ], "Multiple imputation" = mi_result))

# Tipping point: opposing shift (mmHg) applied to missing gaps
shifts <- seq(-70, 70, by = 10)
tipping <- sapply(shifts, function(s) {
  filled <- itt
  filled$gap12[miss] <- pred + s * ifelse(itt$arm[miss] == "Intervention", 1, -1)
  fixef(fit_model(gap12 ~ arm + gap0, filled))[["armIntervention"]]
})
print(data.frame(shift = shifts, contrast = round(tipping, 2)))

png("output/figures/day_night_effects.png", width=1800, height=820, res=160)
par(mar=c(4.7,9,3.5,10), las=1)
y <- c(3,2,1)
plot.new()
plot.window(xlim=range(c(effects[, "lower"]-0.6, effects[, "upper"]+0.6)), ylim=c(0.55,3.5))
title(main="CHESS versus usual care at 12 months", line=1.5)
mtext("Baseline-adjusted estimates with 95% confidence intervals", side=3, line=0)
axis(1)
axis(2, at=y, labels=rownames(effects), tick=FALSE)
mtext("Adjusted difference (mmHg)", 1, line=2.7)
abline(v=0, lty=2, col="gray50")
cols <- c("#9C4826", "#27627B", "#27627B")
segments(effects[, "lower"], y, effects[, "upper"], y, col=cols, lwd=3)
points(effects[, "estimate"], y, col=cols, pch=19, cex=1.3)
text(par("usr")[2], y, sprintf("%.2f [%.2f, %.2f]",effects[,1],effects[,2],effects[,3]),
     pos=4, xpd=NA)
dev.off()

# Figure 2: one refit per center, in site-ID order, with the full model as reference.
center_index <- seq_along(omit_site)
png("output/figures/leave_one_center_out.png", width = 1800, height = 680, res = 200)
par(mar = c(4, 4.8, 0.9, 1.1), las = 1)
plot(center_index, omit_site, type = "n", xaxt = "n", bty = "l",
     xlab = "Center omitted (ordered by site ID)", ylab = "",
     ylim = range(c(-0.26, 0.15, omit_site)))
mtext("Treatment contrast (mmHg)", side = 2, line = 3.3, las = 0)
axis(1, at = c(1, 10, 20, 30, length(omit_site)))
abline(h = 0, col = "grey85")
abline(h = fixef(primary)["armIntervention"], lty = 2, col = "grey40")
points(center_index, omit_site, pch = 19, col = "#234953")
invisible(dev.off())
