# ==============================================================
# File:    scripts/03_clean_orphans.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Joins the OWA orphan inventory to the ST37 well layer,
#          validates the result, and writes the final Capital
#          Region well layer used by the analysis and the app.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

owa_wells <- read_owa_sheet(file.path(paths$raw, "owa", "owa_inventory.xlsx")) |>
  clean_owa_wells()

wells <- st_read(file.path(paths$processed, "wells_st37.gpkg"), quiet = TRUE) |>
  st_transform(crs_metric) |>
  apply_orphans(owa_wells)

agent <- validate_wells(wells)
export_report(agent, filename = file.path(paths$reports, "validation_wells.html"))
if (!all_passed(agent)) stop("Well validation failed: see reports/validation_wells.html")

orphan_agent <- validate_orphans(wells)
export_report(orphan_agent, filename = file.path(paths$reports, "validation_orphans.html"))
if (!all_passed(orphan_agent)) stop("Orphan validation failed: see reports/validation_orphans.html")

st_write(wells, file.path(paths$processed, "wells_capital_region.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)

wells |>
  st_drop_geometry() |>
  count(status, sort = TRUE) |>
  mutate(pct = round(100 * n / sum(n), 1)) |>
  print()

wells |>
  st_drop_geometry() |>
  count(owa_stage, sort = TRUE) |>
  print()