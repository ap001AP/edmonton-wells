# ==============================================================
# File:    tests/testthat/test-clean_permits.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Unit tests for permit cleaning and proximity: types,
#          timezone-safe dates, reporting periods, dropping
#          ungeocoded permits, distance band edges, and nearest-
#          well matching at known distances.
# Author:  Abhi Patel
# ==============================================================

raw_permits <- function() {
  tibble::tibble(
    row_id                = c("1", "2", "3"),
    permit_number         = c("P1", "P2", "P3"),
    issue_date            = c("2023-06-27T00:00:00.000", "2019-01-01T00:00:00.000",
                              "2025-03-05T00:00:00.000"),
    year                  = c("2023", "2019", "2025"),
    job_category          = "Single, Semi-detached & Rowhousing",
    building_type         = "Single Detached House (110)",
    work_type             = "(01) Building - New",
    units_added           = c("1", "2", "1"),
    floor_area            = c("1376", NA, "150"),
    construction_value    = c("172000", "300000", "250000"),
    address               = c(" 4503 - 86 STREET NW ", "A", "B"),
    zoning                = "RF1",
    neighbourhood_numberr = c("4471", "5080", "3090"),
    neighbourhood         = c("TRUMPETER AREA", "BRANDER GARDENS", "CARLISLE"),
    latitude              = c("53.5461", "53.5", NA),
    longitude             = c("-113.4938", "-113.5", NA)
  )
}

test_that("permits get correct types and unshifted dates", {
  out <- clean_permits(raw_permits())
  expect_equal(out$issue_date[1], as.Date("2023-06-27"))
  expect_type(out$units_added, "integer")
  expect_type(out$latitude, "double")
  expect_equal(out$address[1], "4503 - 86 STREET NW")
  expect_equal(out$neighbourhood_number, c("4471", "5080", "3090"))
})

test_that("permit years map to reporting periods", {
  expect_equal(
    permit_period(c(2009L, 2018L, 2023L, 2024L, 2025L, 2026L)),
    c("Earlier records", "Analysis window", "Analysis window",
      "Partial geocoding", "Incomplete", "Incomplete")
  )
})

test_that("ungeocoded permits are dropped and the rest are in metres", {
  out <- permits_to_sf(clean_permits(raw_permits()))
  expect_equal(nrow(out), 2)
  expect_equal(sf::st_crs(out), sf::st_crs(crs_metric))
})

test_that("distance bands include their upper edge", {
  expect_equal(
    as.character(distance_band(c(0, 25, 25.1, 50, 100, 250, 251))),
    c("0-25 m", "0-25 m", "25-50 m", "25-50 m", "50-100 m", "100-250 m", "250 m+")
  )
})

test_that("each permit is matched to its nearest well at the right distance", {
  xy <- sf::st_coordinates(centre_point())
  pt <- function(dx) sf::st_point(c(xy[1] + dx, xy[2]))
  
  permits <- sf::st_sf(row_id = "1", geometry = sf::st_sfc(pt(0), crs = crs_metric))
  wells   <- sf::st_sf(
    licence  = c("A", "B"),
    status   = c("Abandoned", "Active"),
    geometry = sf::st_sfc(pt(30), pt(200), crs = crs_metric)
  )
  
  out <- nearest_well(permits, wells)
  expect_equal(out$nearest_licence, "A")
  expect_equal(out$nearest_dist_m, 30, tolerance = 1e-6)
  expect_equal(as.character(out$dist_band), "25-50 m")
})

test_that("nearest_well refuses mismatched CRS", {
  permits <- sf::st_sf(row_id = "1",
                       geometry = sf::st_sfc(sf::st_point(c(-113.5, 53.5)), crs = crs_display))
  wells   <- sf::st_sf(licence = "A", status = "Abandoned",
                       geometry = centre_point())
  expect_error(nearest_well(permits, wells))
})

test_that("missing API columns are added as empty and order is fixed", {
  df  <- tibble::tibble(b = "x", a = "y")
  out <- complete_schema(df, c("a", "b", "c"))
  expect_equal(names(out), c("a", "b", "c"))
  expect_true(all(is.na(out$c)))
})

test_that("permits clean even when the API omits an all-empty column", {
  raw <- raw_permits() |> dplyr::select(-permit_number, -zoning)
  out <- clean_permits(raw)
  expect_true(all(is.na(out$permit_number)))
  expect_equal(nrow(out), 3)
})