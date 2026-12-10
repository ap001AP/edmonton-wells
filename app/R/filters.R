# ==============================================================
# File:    app/R/filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: The single definition of the map filters (status,
#          drilled-year range, operator), implemented once in R
#          for counts, downloads and popup visibility, and
#          mirrored as a MapLibre expression for the browser.
#          Also defines the play window for the timeline.
#          Wells with no known spud year are always shown.
# Author:  Abhi Patel
# ==============================================================

unknown_year <- 0L

status_draw_order <- c("Reclaimed", "Other", "Abandoned", "Active", "Inactive", "Orphan")

year_in_range <- function(y, years) {
  y == unknown_year | (y >= years[1] & y <= years[2])
}

filter_wells <- function(wells, statuses, years, operators = character(0)) {
  keep <- wells$status %in% statuses & year_in_range(wells$spud_year_filter, years)
  if (length(operators) > 0) keep <- keep & wells$licensee %in% operators
  wells[keep, ]
}

count_visible <- function(wells, statuses, years, operators = character(0)) {
  nrow(filter_wells(wells, statuses, years, operators))
}

popup_still_visible <- function(licence, wells, statuses, years, operators = character(0)) {
  is.null(licence) || licence %in% filter_wells(wells, statuses, years, operators)$licence
}

play_window <- function(years, year_limits) {
  if (years[2] > years[1]) c(years[1], years[2]) else c(years[1], year_limits[2])
}

well_filter_expr <- function(statuses, years, operators = character(0)) {
  expr <- list(
    "all",
    list("in", list("get", "status"), list("literal", as.list(statuses))),
    list(
      "any",
      list("==", list("get", "spud_year_filter"), unknown_year),
      list(
        "all",
        list(">=", list("get", "spud_year_filter"), years[1]),
        list("<=", list("get", "spud_year_filter"), years[2])
      )
    )
  )
  if (length(operators) > 0) {
    expr <- c(expr, list(list("in", list("get", "licensee"), list("literal", as.list(operators)))))
  }
  expr
}