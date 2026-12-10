# ==============================================================
# File:    scripts/run_all.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Runs the full data pipeline in order, then the test
#          suite, from raw downloads to the final validated
#          Capital Region well layer.
# Author:  Abhi Patel
# ==============================================================

pipeline <- c(
  "02_clean_wells.R",
  "03_clean_orphans.R",
  "04_city_layers.R",
  "05_build_db.R",
  "06_analysis.R",
  "07_app_data.R"
)

for (step in pipeline) {
  message("\n── Running ", step, " ──")
  source(here::here("scripts", step), local = new.env())
}

testthat::test_dir(here::here("tests", "testthat"))