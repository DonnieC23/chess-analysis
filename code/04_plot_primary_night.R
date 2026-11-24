# Run from the project root: Rscript code/04_plot_primary_night.R
source("code/03_primary_night.R")
ci <- nlme::intervals(fit, which = "fixed")$fixed["armIntervention", ]
estimate <- c(unname(ci["est."]), b)
lower <- c(unname(ci["lower"]), b - margin)
upper <- c(unname(ci["upper"]), b + margin)

png("output/figures/primary_night_effect.png", width = 1800, height = 850, res = 160)
par(mar = c(4.5, 10.5, 4, 9), family = "sans", las = 1)
plot.new()
plot.window(xlim = range(c(lower - 1, upper + 1, 1)), ylim = c(0.5, 2.5))
title(main = "Effect of CHESS on nighttime systolic blood pressure", line = 2)
mtext("12-month outcome adjusted for baseline nighttime systolic blood pressure", side = 3, line = 0.4)
axis(1, at = pretty(par("usr")[1:2]))
mtext("CHESS minus usual care (mmHg)", side = 1, line = 2.7)
abline(v = 0, lty = 2, col = "gray45")
y <- c(2, 1)
axis(2, at = y, labels = c("Primary mixed model", "Sensitivity GEE"), tick = FALSE, line = 0.3)
segments(lower, y, upper, y, lwd = 3, col = "#246481")
points(estimate, y, pch = 19, cex = 1.45, col = "#123E51")
text(par("usr")[2], y, sprintf("%.2f [%.2f, %.2f]", estimate, lower, upper),
     pos = 4, xpd = NA)
text(par("usr")[2], 2.48, "Difference [95% CI]", pos = 4, xpd = NA, font = 2)
dev.off()
