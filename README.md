# CHESS hypertension trial analysis

STAT 509 final project by Yuchen Xu and Donovan Carmichael. We use participant-level data from the CHESS cluster-randomized trial to study whether a digital hypertension intervention affected nighttime and daytime systolic blood pressure (SBP) differently after 12 months. Healthcare centers were randomized to CHESS or usual care. The original trial studied change in 24-hour mean ambulatory SBP. [Trial registration](https://clinicaltrials.gov/study/NCT05605418) · [Dryad dataset](https://doi.org/10.5061/dryad.18931zdb7)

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

CHESS participants had lower mean SBP in both periods. The direct comparison gave little evidence that the treatment effect differed by period. The primary adjusted intracluster correlation was 0.0062. A working-independence GEE with center-robust uncertainty yielded −0.06 mmHg (95% CI −1.09 to 0.97). Both models use the same observed pairs. Missing follow-up could bias both estimates if it depended on unobserved BP.

![Adjusted treatment effects on the paired outcome and each period](output/figures/day_night_effects.png)

## Reproduce the results

Run these steps from the repository root with R and Python 3 installed. The analysis-ready CSV is included, so step 1 is optional. Install the R packages once:

```r
install.packages(c("nlme", "rmarkdown", "knitr", "here", "tidyverse", "janitor", "naniar", "UpSetR", "skimr", "digest"))
```

Step 2 needs only nlme and step 4 only base R. Step 1 uses the remaining packages and needs pandoc to render, which RStudio includes.

1. `Rscript -e 'rmarkdown::render("code/01_data_prep_2.Rmd")'` builds the [analysis-ready CSV](data/derived/analysis_dataset.csv) from the raw Dryad file.
2. `Rscript code/05_primary_day_night.R` prints the primary and supporting estimates, ICC, GEE and leave-one-center-out sensitivity analyses, model checks and the missing-outcome scenarios for the 27 participants without follow-up. It writes Figure 1 above and [the leave-one-center-out figure](output/figures/leave_one_center_out.png).
3. `python3 code/07_report_tables.py` produces the participant flow and baseline tables, the covariate-adjusted sensitivity analysis and the exploratory diabetes and age-group subgroup results in the primary analysis set.
4. `Rscript code/08_plot_subgroups_slides.R path/to/main.tex` reads the subgroup estimates from the report source and draws the [subgroup forest plot](output/figures/secondary_subgroup_forest_wide.png) used in the slides.

## Data preparation and supporting files

- [Raw trial CSV](data/raw/CHESS_database_revise.csv) and [Dryad variable descriptions](data/dryad_data_README.md).
- [Data preparation notebook](code/01_data_prep_2.Rmd), which creates the [analysis-ready CSV](data/derived/analysis_dataset.csv) and [R dataset](data/derived/analysis_dataset.rds).
- [Data dictionary](output/data_dictionary.csv), [cleaning log](output/data_cleaning_log.csv), [flagged rows](output/data_quality_flagged_rows.csv), and [source traceability](output/tables/traceability.csv).
- [Participant flow](output/tables/flow_counts.csv), [baseline standardized differences](output/baseline_smd.csv), [missingness summaries](output/tables/) and [missingness figure](output/figures/missing_upset.png).

## Progress and remaining work

We prepared the data, completed the primary and sensitivity analyses, and summarized baseline characteristics and exploratory period-specific subgroup analyses. The [report tables script](code/07_report_tables.py) produces those analyses for the report. The earlier [descriptive notebook](code/02_descriptive_summaries.Rmd) and [subgroup script](code/06_secondary_subgroups.R) used period-specific analysis sets. We maintain the editable report and presentation in Overleaf.
