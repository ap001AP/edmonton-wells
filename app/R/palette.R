# ==============================================================
# File:    R/palette.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: One colour per well status, shared by every map,
#          chart, and legend in the project. Reclaimed is muted
#          so long-closed wells recede behind the live story.
# Author:  Abhi Patel
# ==============================================================

status_colours <- c(
  Active    = "#1D9E75",
  Inactive  = "#EF9F27",
  Orphan    = "#E24B4A",
  Abandoned = "#8E86E0",
  Reclaimed = "#5F5E5A",
  Other     = "#B4B2A9"
)