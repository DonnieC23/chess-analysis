# From the repository root: Rscript code/08_plot_subgroups_slides.R path/to/main.tex
# Plot the report's published subgroup estimates and 95% CIs without refitting.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Supply the path to the report's main.tex.")
report <- readLines(args[1], warn = FALSE)
start <- grep("^Nighttime SBP & Diabetes: No", report)
stopifnot(length(start) == 1)
rows <- report[start:(start + 14)]
rows <- rows[grepl("&", rows, fixed = TRUE)]
fields <- strsplit(rows, "&", fixed = TRUE)
number <- function(s) as.numeric(gsub("[^0-9.-]", "", s))
estimate <- vapply(fields, function(x) number(x[4]), numeric(1))
ci <- t(vapply(fields, function(x) number(strsplit(x[5], ",", fixed = TRUE)[[1]]),
               numeric(2)))
group <- vapply(fields, function(x) trimws(x[2]), character(1))
stopifnot(length(estimate) == 14, identical(group[1:7], group[8:14]),
          all(ci[,1] <= estimate & estimate <= ci[,2]))
labels <- sub(" y$", "", gsub("--", "\u2013", group[1:7], fixed = TRUE))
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
