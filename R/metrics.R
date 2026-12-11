# ==============================================================
# File:    R/metrics.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Every headline number in the project, each computed
#          by a named SQL query. Nothing on the dashboard or in
#          the findings memo is typed by hand.
# Author:  Abhi Patel
# ==============================================================

headline_metrics <- function(con, near_m = 100, recent_year = 2000) {
  status <- run_sql(con, "well_status_counts")
  idle   <- run_sql(con, "idle_vs_active")
  homes  <- run_sql(con, "homes_within_distance", params = list(near_m))
  city   <- run_sql(con, "wells_in_city")
  recent <- run_sql(con, "orphans_recent_share", params = list(recent_year))
  
  tibble::tibble(
    metric = c(
      "wells_total", "orphan_wells", "idle_to_active_ratio",
      "homes_permits_near_wells", "homes_units_near_wells", "wells_in_city",
      "pct_orphans_drilled_recent", "pct_all_drilled_recent"
    ),
    value = c(
      sum(status$wells),
      sum(status$wells[status$status == "Orphan"]),
      idle$ratio,
      homes$permits,
      homes$units,
      sum(city$wells),
      recent$pct_orphans_recent,
      recent$pct_all_recent
    ),
    description = c(
      "Drilled oil and gas wells within 100 km of Edmonton",
      "Current orphan wells (OWA inventory, not closed)",
      "Inactive or orphan wells per active well",
      paste0("New-home permits 2018-2023 within ", near_m, " m of a well"),
      paste0("New housing units 2018-2023 within ", near_m, " m of a well"),
      "Wells inside City of Edmonton limits",
      paste0("Share of current orphans (known drill year) drilled ", recent_year, " or later"),
      paste0("Share of all wells (known drill year) drilled ", recent_year, " or later")
    )
  )
}