# ==============================================================
# File:    R/clean_permits.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Cleaning rules for City of Edmonton new-home building
#          permits: column types, timezone-safe dates, reporting
#          periods based on geocoding completeness, and
#          conversion of geocoded permits to the metric CRS.
# Author:  Abhi Patel
# ==============================================================

library(dplyr)

permit_periods <- c(
  "Earlier records", "Analysis window", "Partial geocoding", "Incomplete"
)

permit_period <- function(year) {
  case_when(
    year %in% permit_analysis_years   ~ "Analysis window",
    year %in% permit_incomplete_years ~ "Incomplete",
    year < min(permit_analysis_years) ~ "Earlier records",
    year > max(permit_analysis_years) ~ "Partial geocoding",
    .default = NA_character_
  )
}

clean_permits <- function(raw) {
  raw |>
    complete_schema(permit_fields) |>
    tidy_text() |>
    transmute(
      row_id,
      permit_number,
      issue_date           = as.Date(substr(issue_date, 1, 10)),
      year                 = as.integer(year),
      job_category,
      building_type,
      work_type,
      units_added          = as.integer(units_added),
      floor_area           = as.numeric(floor_area),
      construction_value   = as.numeric(construction_value),
      address,
      zoning,
      neighbourhood_number = neighbourhood_numberr,
      neighbourhood,
      latitude             = as.numeric(latitude),
      longitude            = as.numeric(longitude),
      period               = permit_period(year)
    )
}

permits_to_sf <- function(permits) {
  permits |>
    filter(!is.na(latitude), !is.na(longitude)) |>
    sf::st_as_sf(coords = c("longitude", "latitude"), crs = crs_display, remove = FALSE) |>
    sf::st_transform(crs_metric)
}