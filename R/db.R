# ==============================================================
# File:    R/db.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: DuckDB connection, table loading, and a runner for the
#          named SQL files in sql/. Spatial work is done in sf;
#          the database holds analysis-ready attribute tables.
# Author:  Abhi Patel
# ==============================================================

library(DBI)

db_path <- function() {
  file.path(paths$processed, "edmonton_wells.duckdb")
}

connect_db <- function(path = db_path(), read_only = TRUE) {
  dbConnect(duckdb::duckdb(), dbdir = path, read_only = read_only)
}

run_sql <- function(con, name, params = NULL) {
  sql <- paste(readLines(here::here("sql", paste0(name, ".sql")), warn = FALSE),
               collapse = "\n")
  out <- if (is.null(params)) dbGetQuery(con, sql) else dbGetQuery(con, sql, params = params)
  tibble::as_tibble(out)
}

wells_for_db <- function(wells, city) {
  ll <- sf::st_coordinates(sf::st_transform(wells, crs_display))
  wells |>
    dplyr::mutate(in_city = lengths(sf::st_intersects(wells, city)) > 0) |>
    sf::st_drop_geometry() |>
    dplyr::mutate(lon = ll[, "X"], lat = ll[, "Y"])
}

permits_for_db <- function(permits) {
  permits |>
    sf::st_drop_geometry() |>
    dplyr::mutate(dist_band = as.character(dist_band))
}

load_tables <- function(con, wells, permits) {
  dbWriteTable(con, "wells", wells, overwrite = TRUE)
  dbWriteTable(con, "permits", permits, overwrite = TRUE)
  dbWriteTable(con, "distance_bands", tibble::tibble(
    dist_band  = distance_bands,
    band_order = seq_along(distance_bands)
  ), overwrite = TRUE)
}