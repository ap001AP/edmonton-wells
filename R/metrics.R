# ==============================================================
# File:    R/metrics.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Every headline number in the project, each computed
#          by a named SQL query. Nothing on the dashboard is
#          typed by hand.
# Author:  Abhi Patel
# ==============================================================

headline_metrics <- function(con, near_m = 100) {
  status <- run_sql(con, "well_status_counts")
  idle   <- run_sql(con, "idle_vs_active")
  homes  <- run_sql(con, "homes_within_distance", params = list(near_m))
  city   <- run_sql(con, "wells_in_city")
  
  tibble::tibble(
    metric = c(
      "wells_total", "orphan_wells", "idle_to_active_ratio",
      "homes_permits_near_wells", "homes_units_near_wells", "wells_in_city"
    ),
    value = c(
      sum(status$wells),
      sum(status$wells[status$status == "Orphan"]),
      idle$ratio,
      homes$permits,
      homes$units,
      sum(city$wells)
    ),
    description = c(
      "Drilled oil and gas wells within 100 km of Edmonton",
      "Current orphan wells (OWA inventory, not closed)",
      "Inactive or orphan wells per active well",
      paste0("New-home permits 2018-2023 within ", near_m, " m of a well"),
      paste0("New housing units 2018-2023 within ", near_m, " m of a well"),
      "Wells inside City of Edmonton limits"
    )
  )
}