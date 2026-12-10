# ==============================================================
# File:    tests/testthat/test-app.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Tests the app's filter logic (browser expression and R
#          count) and checks the app data bundle is complete and
#          consistent with the pipeline.
# Author:  Abhi Patel
# ==============================================================

test_that("filter expression carries statuses as an array and the year", {
  expr <- well_filter_expr("Orphan", 1950)
  expect_equal(expr[[2]][[3]], list("literal", list("Orphan")))
  expect_equal(expr[[3]][[3]], 1950)
})

test_that("visible count applies status and year together", {
  wells <- tibble::tibble(
    status           = c("Orphan", "Orphan", "Active", "Reclaimed"),
    spud_year_filter = c(1950L, 2010L, 1950L, 1880L)
  )
  expect_equal(count_visible(wells, c("Orphan", "Reclaimed"), 2000), 2)
  expect_equal(count_visible(wells, character(0), 2026), 0)
})

test_that("app data bundle matches the pipeline", {
  path <- here::here("app", "data", "wells.rds")
  skip_if_not(file.exists(path), "app data not built")
  wells <- readRDS(path)
  expect_equal(nrow(wells), 30651)
  expect_true(all(wells$status %in% names(status_colours)))
  expect_false(anyNA(wells$spud_year_filter))
})

test_that("status counts include every status and respect the year", {
  wells <- tibble::tibble(
    status           = c("Orphan", "Orphan", "Active"),
    spud_year_filter = c(1950L, 2010L, 1950L)
  )
  out <- status_counts(wells, 2000)
  expect_equal(names(out), names(status_colours))
  expect_equal(unname(out[c("Orphan", "Active", "Reclaimed")]), c(1L, 1L, 0L))
})

test_that("KPI tiles agree with the map count", {
  wells <- tibble::tibble(
    status           = c("Orphan", "Inactive", "Abandoned", "Active", "Reclaimed"),
    spud_year_filter = c(1950L, 1960L, 1970L, 1980L, 1990L)
  )
  sel <- c("Orphan", "Inactive", "Abandoned", "Active")
  kpi <- kpi_values(wells, sel, 2026)
  expect_equal(kpi$shown, count_visible(wells, sel, 2026))
  expect_equal(kpi$idle, 2)
})