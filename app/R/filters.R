# ==============================================================
# File:    app/R/filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Pure functions behind the map filters: the MapLibre
#          filter expression sent to the browser and the matching
#          visible-well count computed in R.
# Author:  Abhi Patel
# ==============================================================

status_draw_order <- c("Reclaimed", "Other", "Abandoned", "Active", "Inactive", "Orphan")

well_filter_expr <- function(statuses, year) {
  list(
    "all",
    list("in", list("get", "status"), list("literal", as.list(statuses))),
    list("<=", list("get", "spud_year_filter"), year)
  )
}

count_visible <- function(wells, statuses, year) {
  sum(wells$status %in% statuses & wells$spud_year_filter <= year)
}