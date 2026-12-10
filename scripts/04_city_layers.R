# ==============================================================
# File:    scripts/04_city_layers.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Builds the new-home permit layer: cleans permits,
#          keeps geocoded ones, matches each to its nearest well,
#          validates, and writes permits and the city boundary
#          for analysis and the app.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

coe_dir <- file.path(paths$raw, "coe")

city <- st_read(file.path(coe_dir, "city_boundary.geojson"), quiet = TRUE) |>
  st_transform(crs_metric) |>
  st_union()

wells <- st_read(file.path(paths$processed, "wells_capital_region.gpkg"), quiet = TRUE) |>
  st_transform(crs_metric)

permits <- read.csv(file.path(coe_dir, "permits_new_homes.csv"), colClasses = "character") |>
  clean_permits()

permits_sf <- permits |>
  permits_to_sf() |>
  nearest_well(wells)

agent <- validate_permits(permits_sf, city)
export_report(agent, filename = file.path(paths$reports, "validation_permits.html"))
if (!all_passed(agent)) stop("Permit validation failed: see reports/validation_permits.html")

st_write(permits_sf, file.path(paths$processed, "permits_new_homes.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)
st_write(st_sf(geometry = city), file.path(paths$processed, "city_boundary.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)

permits |>
  count(period, geocoded = !is.na(latitude)) |>
  print()

permits_sf |>
  st_drop_geometry() |>
  filter(period == "Analysis window") |>
  group_by(dist_band) |>
  summarise(permits = n(), units = sum(units_added), .groups = "drop") |>
  print()