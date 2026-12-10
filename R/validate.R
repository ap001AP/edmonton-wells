# ==============================================================
# File:    R/validate.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: pointblank validation agents for each processed
#          dataset. Each agent checks the rules the rest of the
#          project depends on and produces an HTML report.
# Author:  Abhi Patel
# ==============================================================

library(pointblank)

validate_wells <- function(wells) {
  tbl <- wells |>
    sf::st_drop_geometry() |>
    dplyr::mutate(
      dist_km = as.numeric(sf::st_distance(wells, centre_point())[, 1]) / 1000
    )
  
  create_agent(
    tbl,
    tbl_name = "wells_capital_region",
    label    = "Capital Region wells (AER ST37)"
  ) |>
    rows_distinct(columns = c(licence)) |>
    col_vals_not_null(columns = c(licence, licensee, licence_status, status)) |>
    col_vals_in_set(columns = c(status), set = well_statuses) |>
    col_vals_not_in_set(columns = c(licensee), set = excluded_licensees) |>
    col_vals_between(
      columns = c(spud_date),
      left    = valid_spud_range[1],
      right   = valid_spud_range[2],
      na_pass = TRUE
    ) |>
    col_vals_lte(columns = c(dist_km), value = region_radius_km) |>
    interrogate()
}

validate_orphans <- function(wells) {
  create_agent(
    sf::st_drop_geometry(wells),
    tbl_name = "wells_with_orphans",
    label    = "Capital Region wells joined to OWA inventory"
  ) |>
    col_vals_in_set(columns = c(owa_stage), set = c(owa_stage_levels, NA)) |>
    col_vals_in_set(
      columns       = c(owa_stage),
      set           = owa_current_stages,
      preconditions = \(x) dplyr::filter(x, status == "Orphan")
    ) |>
    interrogate()
}

validate_permits <- function(permits, city) {
  tbl <- permits |>
    mutate(in_city = lengths(sf::st_intersects(permits, sf::st_buffer(city, 100))) > 0) |>
    sf::st_drop_geometry() |>
    mutate(issue_year = as.integer(format(issue_date, "%Y")))
  
  create_agent(
    tbl,
    tbl_name = "permits_new_homes",
    label    = "New-home building permits (City of Edmonton)"
  ) |>
    rows_distinct(columns = c(row_id)) |>
    col_vals_not_null(columns = c(issue_date, units_added, nearest_licence)) |>
    col_vals_gt(columns = c(units_added), value = 0) |>
    col_vals_equal(columns = c(year), value = vars(issue_year)) |>
    col_vals_equal(columns = c(in_city), value = TRUE) |>
    col_vals_in_set(columns = c(period), set = permit_periods) |>
    interrogate()
}