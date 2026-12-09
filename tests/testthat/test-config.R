# ==============================================================
# File:    tests/testthat/test-config.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Guards the core configuration: metric CRS really is
#          projected in metres, display CRS is lat/long, and
#          the study region settings are sensible.
# Author:  Abhi Patel
# ==============================================================

test_that("metric CRS is projected and measured in metres", {
  crs <- sf::st_crs(crs_metric)
  expect_false(sf::st_is_longlat(crs))
  expect_equal(crs$units_gdal, "metre")
})

test_that("display CRS is geographic lat/long", {
  expect_true(sf::st_is_longlat(sf::st_crs(crs_display)))
})

test_that("Edmonton centre is in Alberta", {
  expect_true(edmonton_centre[["lat"]] > 49 && edmonton_centre[["lat"]] < 60)
  expect_true(edmonton_centre[["lon"]] > -120 && edmonton_centre[["lon"]] < -110)
})

test_that("status vocabulary has no duplicates", {
  expect_equal(length(well_statuses), length(unique(well_statuses)))
})

test_that("every status has exactly one colour", {
  expect_setequal(names(status_colours), well_statuses)
})