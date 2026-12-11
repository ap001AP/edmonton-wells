# ==============================================================
# File:    app/R/filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: The single definition of the map filters (status,
#          drilled-year range, operator, unknown drill years),
#          implemented once in R for counts, downloads and popup
#          visibility, and mirrored as MapLibre expressions for
#          the browser. Also the play window and the story-mode
#          highlight filter.
# Author:  Abhi Patel
# ==============================================================

unknown_year <- 0L

status_draw_order <- c("Reclaimed", "Other", "Abandoned", "Active", "Inactive", "Orphan")

year_in_range <- function(y, years, include_unknown = TRUE) {
  known <- y >= years[1] & y <= years[2]
  if (include_unknown) known | y == unknown_year else known
}

filter_wells <- function(wells, statuses, years, operators = character(0),
                         include_unknown = TRUE) {
  keep <- wells$status %in% statuses &
    year_in_range(wells$spud_year_filter, years, include_unknown)
  if (length(operators) > 0) keep <- keep & wells$licensee %in% operators
  wells[keep, ]
}

count_visible <- function(wells, statuses, years, operators = character(0),
                          include_unknown = TRUE) {
  nrow(filter_wells(wells, statuses, years, operators, include_unknown))
}

popup_still_visible <- function(open, wells, statuses, years, operators = character(0),
                                include_unknown = TRUE, homes = TRUE) {
  if (is.null(open)) return(TRUE)
  if (startsWith(open, "permit:")) return(isTRUE(homes))
  open %in% filter_wells(wells, statuses, years, operators, include_unknown)$licence
}

play_window <- function(years, year_limits) {
  if (years[2] > years[1]) c(years[1], years[2]) else c(years[1], year_limits[2])
}

well_filter_expr <- function(statuses, years, operators = character(0),
                             include_unknown = TRUE) {
  in_years <- list(
    "all",
    list(">=", list("get", "spud_year_filter"), years[1]),
    list("<=", list("get", "spud_year_filter"), years[2])
  )
  year_clause <- if (include_unknown) {
    list("any", list("==", list("get", "spud_year_filter"), unknown_year), in_years)
  } else {
    in_years
  }
  expr <- list(
    "all",
    list("in", list("get", "status"), list("literal", as.list(statuses))),
    year_clause
  )
  if (length(operators) > 0) {
    expr <- c(expr, list(list("in", list("get", "licensee"), list("literal", as.list(operators)))))
  }
  expr
}

highlight_filter_expr <- function(licences) {
  list("in", list("get", "licence"), list("literal", as.list(licences)))
}