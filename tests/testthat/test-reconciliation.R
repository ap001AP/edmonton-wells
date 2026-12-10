# ==============================================================
# File:    tests/testthat/test-reconciliation.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Compares pipeline output with wells verified by hand
#          against AER sources. Skipped when the processed data
#          has not been built (e.g. on GitHub Actions).
# Author:  Abhi Patel
# ==============================================================

test_that("golden wells match hand-verified values", {
  gpkg <- file.path(paths$processed, "wells_capital_region.gpkg")
  skip_if_not(file.exists(gpkg), "processed wells not built")
  
  golden <- read.csv(file.path(paths$fixtures, "golden_wells.csv"),
                     colClasses = "character")
  wells  <- sf::st_read(gpkg, quiet = TRUE) |> sf::st_drop_geometry()
  got    <- wells[match(golden$licence, wells$licence), ]
  
  expect_equal(got$licensee,       golden$licensee)
  expect_equal(got$licence_status, golden$licence_status)
  expect_equal(got$location,       golden$location)
  expect_equal(got$status,         golden$expected_status)
})

test_that("SQL status counts match the R pipeline", {
  skip_if_not(file.exists(db_path()), "database not built")
  r_counts <- sf::st_read(file.path(paths$processed, "wells_capital_region.gpkg"), quiet = TRUE) |>
    sf::st_drop_geometry() |>
    dplyr::count(status)
  
  con <- connect_db()
  withr::defer(DBI::dbDisconnect(con, shutdown = TRUE))
  sql_counts <- run_sql(con, "well_status_counts")
  
  expect_equal(sql_counts$wells[match(r_counts$status, sql_counts$status)], r_counts$n)
})