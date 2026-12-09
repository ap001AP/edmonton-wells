# ==============================================================
# File:    tests/testthat/test-validate.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Confirms the wells validation agent passes clean data
#          and catches each class of bad data it is meant to:
#          duplicate licences, unknown statuses, and wells
#          outside the study region.
# Author:  Abhi Patel
# ==============================================================

make_wells <- function(licence = c("A", "B"), status = "Active",
                       geometry = rep(centre_point(), length(licence))) {
  sf::st_sf(
    licence        = licence,
    licensee       = "Example Energy Ltd.",
    licence_status = "Issued",
    status         = status,
    spud_date      = as.Date("2000-01-01"),
    geometry       = geometry
  )
}

test_that("clean wells pass validation", {
  expect_true(all_passed(validate_wells(make_wells())))
})

test_that("duplicate licences fail validation", {
  expect_false(all_passed(validate_wells(make_wells(licence = c("A", "A")))))
})

test_that("unknown statuses fail validation", {
  expect_false(all_passed(validate_wells(make_wells(status = "Producing"))))
})

test_that("wells outside the study region fail validation", {
  xy  <- sf::st_coordinates(centre_point())
  far <- sf::st_sfc(
    sf::st_point(c(xy[1], xy[2])),
    sf::st_point(c(xy[1] + 150000, xy[2])),
    crs = crs_metric
  )
  expect_false(all_passed(validate_wells(make_wells(geometry = far))))
})

test_that("historic 1890s wells pass validation", {
  wells <- make_wells()
  wells$spud_date[1] <- as.Date("1897-01-01")
  expect_true(all_passed(validate_wells(wells)))
})