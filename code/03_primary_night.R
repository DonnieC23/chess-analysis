# From the project root: Rscript code/03_primary_night.R
# Input produced by code/01_data_prep_2.Rmd.
d <- read.csv("data/derived/analysis_dataset.csv")
stopifnot(!anyNA(d[c("subjid", "arm", "site", "pop_night_cc", "pop_itt")]),
          !anyDuplicated(d$subjid), setequal(d$arm, c("Control", "Intervention")),
          all(tapply(d$arm, d$site, function(x) length(unique(x))) == 1),
          all(d$pop_night_cc == (d$pop_itt & complete.cases(d[c("night_sbp_0", "night_sbp_12")]))))
d$arm <- factor(d$arm, levels = c("Control", "Intervention"))
d$site <- factor(d$site)
print(with(subset(d, pop_itt), table(arm, missing_baseline = is.na(night_sbp_0),
                                    missing_followup = is.na(night_sbp_12))))
a <- droplevels(d[d$pop_night_cc, ])
print(with(a, table(arm)))
print(with(unique(a[c("arm", "site")]), table(arm)))
model <- night_sbp_12 ~ arm + night_sbp_0
fit <- nlme::lme(model, random = ~ 1 | site, data = a, method = "REML")
print(summary(fit)$tTable)
print(nlme::intervals(fit, which = "fixed")$fixed)
v <- as.numeric(nlme::VarCorr(fit)[, "Variance"])
print(c(center_variance = v[1], residual_variance = v[2], ICC = v[1]/sum(v)))

# Gaussian identity-link GEE with working independence solves the OLS score.
# Aggregate scores by randomized center for cluster-robust (CR1) inference.
gee <- lm(model, data = a)
X <- model.matrix(gee)
scores <- rowsum(X * residuals(gee), a$site)
bread <- solve(crossprod(X))
G <- nrow(scores)
N <- nrow(X)
correction <- G/(G - 1) * (N - 1)/(N - ncol(X))
covariance <- correction * bread %*% crossprod(scores) %*% bread
b <- unname(coef(gee)["armIntervention"])
se <- sqrt(covariance["armIntervention", "armIntervention"])
margin <- qt(.975, G - 1) * se
print(c(GEE_difference = b, lower = b - margin, upper = b + margin,
        p = 2 * pt(-abs(b/se), G - 1)))
