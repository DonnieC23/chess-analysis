# CHESS hypertension trial analysis

STAT 509 final project by Yuchen Xu and Donovan Carmichael. We use participant-level data from the CHESS cluster-randomized trial to study whether a digital hypertension intervention affected nighttime and daytime systolic blood pressure (SBP) differently after 12 months. Healthcare centers were randomized to CHESS or usual care. The original trial studied change in 24-hour mean ambulatory SBP. ClinicalTrials.gov lists the phase as **Not Applicable**. The trial was **phase III–like in purpose**, evaluating the program’s effectiveness in routine primary care after pilot evaluation. [Trial registration](https://clinicaltrials.gov/study/NCT05605418) · [Design protocol](https://doi.org/10.1016/j.ahj.2024.03.018) · [Dryad dataset](https://doi.org/10.5061/dryad.18931zdb7)

## Course documents

| Milestone | Project document |
| --- | --- |
| 1. Initial topic ideas | [Topic ideas](output/01_Topic_Ideas.docx) |
| 2. Topic selection and proposal | [Final topic proposal](output/02_Final_Topic_Proposal.docx) |
| 3. Final written report | [Read the report (PDF)](output/CHESS_Final_Written_Report.pdf) · [Edit the report in Overleaf](https://www.overleaf.com/project/6b0e2df2c22685ef07bd7fac) |
| 4. Class presentation | [View the slides (PDF)](output/CHESS_Final_Slides.pdf) · [Edit the slides in Overleaf](https://www.overleaf.com/project/6b1314e5b0e7561057418d67) |

The proposal records our original nighttime question. The final report and slides present the paired day–night comparison adopted after instructor feedback.

## Primary question and findings

Does the CHESS effect differ between nighttime and daytime at 12 months? The primary outcome is each participant’s nighttime mean SBP minus daytime mean SBP. We compare this paired difference across treatment arms, adjust for the same participant’s baseline day–night difference (night minus day), and fit a random intercept for center. Negative treatment contrasts indicate a larger nighttime reduction. The analysis includes 1,639 of 1,666 participants across all 41 centers, analyzed by randomized assignment. Follow-up pairs were missing for 12 of 848 intervention participants and 15 of 818 usual-care participants.

| Comparison | Adjusted CHESS minus usual care, mmHg (95% CI) | p-value |
| --- | ---: | ---: |
| Primary: nighttime minus daytime SBP | −0.05 (−1.10 to 1.00) | 0.917 |
| Supporting: nighttime SBP | −5.86 (−7.96 to −3.75) | <0.001 |
| Supporting: daytime SBP | −5.76 (−7.73 to −3.78) | <0.001 |

CHESS participants had lower mean SBP in both periods. The direct comparison gave little evidence that the treatment effect differed by period. The primary adjusted intracluster correlation was 0.0062. A working-independence GEE with center-robust uncertainty yielded −0.06 mmHg (95% CI −1.09 to 0.97). Both models use the same observed pairs. The 95% CI allows up to 1.10 mmHg greater lowering at night or 1.00 mmHg greater lowering during the day. A formal equivalence conclusion would require a prespecified, clinically justified margin.

Multiple imputation included all 1,666 randomized participants and estimated the day–night contrast at −0.07 mmHg (95% CI −1.14 to 0.99). A separate exploratory sensitivity analysis shifted the predicted gaps for the 27 participants with missing follow-up by ±5 mmHg in opposite directions by arm and refit the primary model. A 5 mmHg shift is about half the residual standard deviation of the gap (9.4 mmHg). We also examined shifts from −70 to +70 mmHg and used 2 mmHg as a post hoc benchmark for interpreting the change in the estimated contrast.

![Adjusted treatment effects on the paired outcome and each period](output/figures/day_night_effects.png)

## Reproduce the results

Run these steps from the repository root. The analysis-ready CSV is included, so data preparation is optional. Install the R packages once.

```r
install.packages(c("nlme", "mice", "geepack", "ggplot2", "rmarkdown", "knitr",
                   "here", "tidyverse", "janitor", "naniar", "UpSetR", "skimr", "digest"))
```

1. `Rscript -e 'rmarkdown::render("code/01_data_prep_2.Rmd")'` builds the [analysis-ready CSV](data/derived/analysis_dataset.csv) from the raw Dryad file. Rendering requires Pandoc, which RStudio includes.
2. `Rscript -e 'rmarkdown::render("code/02_descriptive_summaries.Rmd")'` generates [Table 1 (participant flow)](output/tables/report_table_1.csv) and [Table 2 (paired baseline characteristics)](output/tables/report_table_2.csv).
3. `Rscript code/05_primary_day_night.R` prints the primary and period-specific estimates, ICC, center-robust GEE, leave-one-center-out analysis, and model checks. It also runs the missing-outcome refits, the multiple-imputation ITT analysis, and the tipping-point analysis. It writes the [primary effect figure](output/figures/day_night_effects.png) and [leave-one-center-out figure](output/figures/leave_one_center_out.png).
4. `Rscript code/06_secondary_subgroups.R` reproduces Appendix A of the report (Tables 6–8 and Figure 3), including the exploratory diabetes and age-group estimates, interaction tests and cell counts in [`output/tables`](output/tables/) and the [subgroup forest plot](output/figures/secondary_subgroup_forest.png). The reduced model for the likelihood-ratio interaction test retains the subgroup main effect.
5. `Rscript code/07_sensitivity_checks.R` prints the five-covariate sensitivity estimates for nighttime, daytime and the paired contrast. It also reproduces the loss-to-follow-up rates, the exchangeable logistic GEE, and the exact two-sided center-level permutation test. The permutation comparison preserves the number of centers in each arm and uses the difference in participant loss rates.
### Written report tables and figures

| Report item | Output | Script |
| --- | --- | --- |
| Table 1 | Participant flow | [`02_descriptive_summaries.Rmd`](code/02_descriptive_summaries.Rmd) |
| Table 2 | Paired baseline characteristics and SMDs | [`02_descriptive_summaries.Rmd`](code/02_descriptive_summaries.Rmd) |
| Table 3 | Primary and period-specific treatment effects | [`05_primary_day_night.R`](code/05_primary_day_night.R) |
| Table 4 | Complete-case and multiple-imputation estimates | [`05_primary_day_night.R`](code/05_primary_day_night.R) |
| Table 5 | Missing-outcome tipping-point analysis | [`05_primary_day_night.R`](code/05_primary_day_night.R) |
| Table 6 | Exploratory subgroup interaction tests | [`06_secondary_subgroups.R`](code/06_secondary_subgroups.R) |
| Table 7 | Treatment effects within subgroups | [`06_secondary_subgroups.R`](code/06_secondary_subgroups.R) |
| Table 8 | Subgroup cell counts | [`06_secondary_subgroups.R`](code/06_secondary_subgroups.R) |
| Figure 1 | [Primary and period-specific treatment effects](output/figures/day_night_effects.png) | [`05_primary_day_night.R`](code/05_primary_day_night.R) |
| Figure 2 | [Leave-one-center-out sensitivity analysis](output/figures/leave_one_center_out.png) | [`05_primary_day_night.R`](code/05_primary_day_night.R) |
| Figure 3 | [Exploratory subgroup forest plot](output/figures/secondary_subgroup_forest.png) | [`06_secondary_subgroups.R`](code/06_secondary_subgroups.R) |

The subgroup script also generates the [wide version of Figure 3](output/figures/secondary_subgroup_forest_wide.png) for the slides.

## Data preparation and supporting files

- [Raw trial CSV](data/raw/CHESS_database_revise.csv) and [Dryad variable descriptions](data/dryad_data_README.md).
- [Data preparation notebook](code/01_data_prep_2.Rmd), which creates the [analysis-ready CSV](data/derived/analysis_dataset.csv) and [R dataset](data/derived/analysis_dataset.rds).
- [Data dictionary](output/data_dictionary.csv), [cleaning log](output/data_cleaning_log.csv), [flagged rows](output/data_quality_flagged_rows.csv), and [source traceability](output/tables/traceability.csv).
- [Participant flow](output/tables/flow_counts.csv), [baseline standardized differences](output/baseline_smd.csv), [missingness summaries](output/tables/) and [missingness figure](output/figures/missing_upset.png).

## Editable report and slides

We maintain the report and presentation in Overleaf. See the course documents above for the editable projects and PDF copies.
