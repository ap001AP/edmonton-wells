# ==============================================================
# File:    app/R/summaries.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Live numbers derived from filter_wells(): per-status
#          badge counts, KPI tiles, the drilled-per-year
#          histogram, wells per decade by status, and the status
#          breakdown of the current selection.
# Author:  Abhi Patel
# ==============================================================

status_counts <- function(wells, years, operators = character(0), include_unknown = TRUE) {
  visible <- filter_wells(wells, names(status_colours), years, operators, include_unknown)
  counts  <- table(factor(visible$status, levels = names(status_colours)))
  setNames(as.integer(counts), names(counts))
}

kpi_values <- function(wells, statuses, years, operators = character(0),
                       include_unknown = TRUE) {
  n <- status_counts(wells, years, operators, include_unknown)[statuses]
  list(
    shown  = sum(n),
    orphan = sum(n[names(n) == "Orphan"]),
    active = sum(n[names(n) == "Active"]),
    idle   = sum(n[names(n) %in% c("Inactive", "Abandoned")])
  )
}

drill_histogram <- function(wells, statuses, year_limits, operators = character(0)) {
  keep <- wells$status %in% statuses & wells$spud_year_filter != unknown_year
  if (length(operators) > 0) keep <- keep & wells$licensee %in% operators
  all_years <- seq(year_limits[1], year_limits[2])
  tibble::tibble(
    year = all_years,
    n    = as.integer(table(factor(wells$spud_year_filter[keep], levels = all_years)))
  )
}

decade_status_counts <- function(visible, year_limits) {
  decades <- seq(floor(year_limits[1] / 10) * 10, floor(year_limits[2] / 10) * 10, by = 10)
  known   <- visible[visible$spud_year_filter != unknown_year, ]
  counts  <- table(
    factor(floor(known$spud_year_filter / 10) * 10, levels = decades),
    factor(known$status, levels = names(status_colours))
  )
  tibble::tibble(
    decade = rep(decades, times = length(status_colours)),
    status = rep(names(status_colours), each = length(decades)),
    n      = as.integer(counts)
  )
}

status_breakdown <- function(visible) {
  levels <- rev(status_draw_order)
  n      <- as.integer(table(factor(visible$status, levels = levels)))
  total  <- sum(n)
  tibble::tibble(
    status = levels,
    n      = n,
    pct    = if (total == 0) rep(0, length(n)) else round(100 * n / total, 1)
  )
}