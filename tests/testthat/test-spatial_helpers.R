# ==============================================================
# File:    tests/testthat/test-spatial_helpers.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Verifies the study region is a true 100 km circle in
#          metres, that the edge of the region is respected, and
#          that data in the wrong CRS is rejected.
# Author:  Abhi Patel
# ==============================================================

test_that("study region is a 100 km circle in the metric CRS", {
  region <- study_region()
  expect_equal(sf::st_crs(region), sf::st_crs(crs_metric))
  expect_equal(as.numeric(sf::st_area(region)), pi * 100000^2, tolerance = 0.01)
})

test_that("wells inside the radius are kept and outside are dropped", {
  centre <- sf::st_sfc(
    sf::st_point(c(edmonton_centre[["lon"]], edmonton_centre[["lat"]])),
    crs = crs_display
  ) |> sf::st_transform(crs_metric)
  xy <- sf::st_coordinates(centre)
  
  offsets_km <- c(0, 50, 99, 101, 150)
  wells <- sf::st_sf(
    id = seq_along(offsets_km),
    geometry = sf::st_sfc(
      lapply(offsets_km, \(d) sf::st_point(c(xy[1] + d * 1000, xy[2]))),
      crs = crs_metric
    )
  )
  expect_equal(filter_to_region(wells)$id, 1:3)
})

test_that("filter_to_region refuses data in the wrong CRS", {
  wells <- sf::st_sf(
    id = 1,
    geometry = sf::st_sfc(sf::st_point(c(-113.5, 53.5)), crs = crs_display)
  )
  expect_error(filter_to_region(wells))
})