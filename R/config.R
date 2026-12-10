# ==============================================================
# File:    R/config.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Single source of truth for the study region,
#          coordinate reference systems, file paths, and the
#          allowed well-status vocabulary.
# Author:  Abhi Patel
# ==============================================================

library(here)

crs_display <- 4326
crs_metric  <- 3400

permit_analysis_years   <- 2018:2023
permit_incomplete_years <- 2025:2026

edmonton_centre  <- c(lon = -113.4938, lat = 53.5461)
region_radius_km <- 100

paths <- list(
  raw       = here("data", "raw"),
  processed = here("data", "processed"),
  app_data  = here("app", "data"),
  reports   = here("reports"),
  fixtures  = here("tests", "testthat", "fixtures")
)

well_statuses <- c(
  "Active", "Inactive", "Orphan", "Abandoned", "Reclaimed", "Other"
)

valid_spud_range <- c(as.Date("1880-01-01"), Sys.Date())