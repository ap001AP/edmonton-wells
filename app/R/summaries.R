# ==============================================================
# File:    app/R/summaries.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Pure functions behind the live numbers: per-status
#          counts for the sidebar badges and the KPI tiles in
#          the header, both derived from the same filter state.
# Author:  Abhi Patel
# ==============================================================

status_counts <- function(wells, year) {
  keep   <- wells$spud_year_filter <= year
  counts <- table(factor(wells$status[keep], levels = names(status_colours)))
  setNames(as.integer(counts), names(counts))
}

kpi_values <- function(wells, statuses, year) {
  n <- status_counts(wells, year)[statuses]
  list(
    shown  = sum(n),
    orphan = sum(n[names(n) == "Orphan"]),
    active = sum(n[names(n) == "Active"]),
    idle   = sum(n[names(n) %in% c("Inactive", "Abandoned")])
  )
}