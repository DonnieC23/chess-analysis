library(tidyverse)   # dplyr, ggplot2, readr, tidyr, forcats: data wrangling and plotting
library(here)        # file paths relative to the project root

library(lme4)        # lmer() for the mixed model with a random intercept for Siteid
library(lmerTest)    # p-values and Satterthwaite df; load after lme4
library(pbkrtest)    # Kenward-Roger small-sample correction (important with only 41 clusters)
library(emmeans)     # adjusted means, treatment contrasts, subgroup-specific effects for interactions
library(performance) # icc(), check_model(), r2(): ICC and assumption checks in one place
library(broom.mixed) # tidy() for lmer output, convenient for building results tables
library(parameters)  # model_parameters() with KR/Satterthwaite CIs and p-values


