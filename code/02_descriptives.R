library(tidyverse)   # dplyr, ggplot2, readr, tidyr, forcats: data wrangling and plotting
library(here)        # file paths relative to the project root

library(gtsummary)   # tbl_summary(by = group) for Table 1; tbl_merge() and as_gt() for export
library(gt)          # polished table formatting
library(flextable)   # use this if you want to export tables into Word
library(cobalt)      # standardized mean differences / love.plot() for baseline balance (instead of p-values)
library(ggdist)      # optional: nicer distribution plots by arm
library(patchwork)   # combine multiple ggplots into one figure panel
library(DiagrammeR)  # optional: participant flow diagram (or build it manually with ggplot2)

