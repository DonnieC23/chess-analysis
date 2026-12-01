# CHESS hypertension trial analysis

STAT 509 final project by Yuchen Xu and Donovan Carmichael. We use participant-level data from the CHESS cluster-randomized trial to study whether a digital hypertension intervention affected nighttime and daytime systolic blood pressure (SBP) differently after 12 months. Healthcare centers were randomized to CHESS or usual care. The original trial studied change in 24-hour mean ambulatory SBP. [Trial registration](https://clinicaltrials.gov/study/NCT05605418) · [Dryad dataset](https://doi.org/10.5061/dryad.18931zdb7)

## Course documents

| Milestone | Project document |
| --- | --- |
| 1. Initial topic ideas | [Topic ideas](output/01_Topic_Ideas.docx) |
| 2. Topic selection and proposal | [Final topic proposal](output/02_Final_Topic_Proposal.docx) |
| 3. Current group progress update | [Edit in Overleaf](https://www.overleaf.com/project/6b0e2df2c22685ef07bd7fac) |

We edit the live draft together in Overleaf and will archive the agreed final report here. The [earlier Word update](output/03_Progress_Update.docx) includes the descriptive and subgroup results for integration into the shared draft. The proposal records the original nighttime question. The progress update documents the revised day–night question following instructor feedback. An [earlier individual progress summary](output/Yuchen_Progress_Update.pdf) is also available.

## Primary question and preliminary findings

Does the CHESS effect differ between nighttime and daytime at 12 months? The primary outcome is each participant’s nighttime mean SBP minus daytime mean SBP. We compare this paired difference across treatment arms, adjust for the same participant’s baseline day–night difference (night minus day), and fit a random intercept for center. Negative treatment contrasts indicate a larger nighttime reduction. The analysis includes 1,639 of 1,666 participants across all 41 centers, analyzed by randomized assignment. Follow-up pairs were missing for 12 of 848 intervention participants and 15 of 818 usual-care participants.

| Comparison | Adjusted CHESS minus usual care, mmHg (95% CI) | p-value |
| --- | ---: | ---: |
| Primary: nighttime minus daytime SBP | −0.05 (−1.10 to 1.00) | 0.917 |
| Supporting: nighttime SBP | −5.86 (−7.96 to −3.75) | <0.001 |
| Supporting: daytime SBP | −5.76 (−7.73 to −3.78) | <0.001 |

CHESS participants had lower mean SBP in both periods. The direct comparison gave little evidence that the treatment effect differed by period. The primary adjusted intracluster correlation was 0.0062. A working-independence GEE with center-robust uncertainty yielded −0.06 mmHg (95% CI −1.09 to 0.97). Both models use the same observed pairs. Missing follow-up could bias both estimates if it depended on unobserved BP.

![Adjusted treatment effects on the paired outcome and each period](output/figures/day_night_effects.png)

## Reproduce the results

Open the [RStudio project](chess-analysis.Rproj) or run these commands from the repository root with R and the nlme package installed. The analysis-ready CSV is included in the repository.

```sh
Rscript code/05_primary_day_night.R
```

The [primary script](code/05_primary_day_night.R) prints the effect estimates, intervals, p-values, analysis counts, ICC, sensitivity analysis and model checks. It generates both Figure 1 above and [Figure 2, the leave-one-center-out analysis](output/figures/leave_one_center_out.png). To reproduce the earlier nighttime-only figure, run `Rscript code/04_plot_primary_night.R`; the [plot script](code/04_plot_primary_night.R) sources the [nighttime model](code/03_primary_night.R). Its [results text](output/yuchen_primary_results.txt) and [figure](output/figures/primary_night_effect.png) document that supporting comparison.

## Data preparation and supporting files

- [Raw trial CSV](data/raw/CHESS_database_revise.csv) and [Dryad variable descriptions](data/dryad_data_README.md).
- [Data preparation notebook](code/01_data_prep.Rmd), which creates the [analysis-ready CSV](data/derived/analysis_dataset.csv) and [R dataset](data/derived/analysis_dataset.rds).
- [Data dictionary](output/data_dictionary.csv), [cleaning log](output/data_cleaning_log.csv), [flagged rows](output/data_quality_flagged_rows.csv), and [source traceability](output/tables/traceability.csv).
- [Participant flow](output/tables/flow_counts.csv), [baseline standardized differences](output/baseline_smd.csv), [missingness summaries](output/tables/) and [missingness figure](output/figures/missing_upset.png).

## Progress and remaining work

We prepared the data, completed the primary and sensitivity analyses, and summarized baseline characteristics and exploratory period-specific subgroup analyses. The [descriptive notebook](code/02_descriptive_summaries.Rmd) and [subgroup script](code/06_secondary_subgroups.R) document those analyses. We are integrating the sections in Overleaf and reviewing the full report together.
