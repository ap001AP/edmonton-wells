# ==============================================================
# File:    R/palette.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: One colour per well status plus the new-home permit
#          colour, shared by every map, chart, legend, and the
#          app (copied into app/R by scripts/07_app_data.R).
# Author:  Abhi Patel
# ==============================================================

status_colours <- c(
  Active    = "#1D9E75",
  Inactive  = "#EF9F27",
  Orphan    = "#E24B4A",
  Abandoned = "#8E86E0",
  Reclaimed = "#4FB3BF",
  Other     = "#B4B2A9"
)

permit_colour <- "#F2E6C9"