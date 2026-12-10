# ==============================================================
# File:    scripts/05_build_db.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Builds the DuckDB analysis database from the final
#          well and permit layers, adding an in-city flag and
#          lat/long for each well.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

city <- st_read(file.path(paths$processed, "city_boundary.gpkg"), quiet = TRUE) |>
  st_transform(crs_metric)

wells <- st_read(file.path(paths$processed, "wells_capital_region.gpkg"), quiet = TRUE) |>
  st_transform(crs_metric) |>
  wells_for_db(city)

permits <- st_read(file.path(paths$processed, "permits_new_homes.gpkg"), quiet = TRUE) |>
  permits_for_db()

if (file.exists(db_path())) file.remove(db_path())
con <- connect_db(read_only = FALSE)
load_tables(con, wells, permits)

for (tbl in dbListTables(con)) {
  message(tbl, ": ", dbGetQuery(con, paste("SELECT COUNT(*) AS n FROM", tbl))$n, " rows")
}

dbDisconnect(con, shutdown = TRUE)