# ==============================================================
# File:    tests/testthat/test-app.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Tests the app's single filter definition: browser
#          expression, R filtering, popup visibility, the play
#          window, badge and KPI counts, the drilled-year
#          histogram, decade and status-breakdown panels,
#          unknown-year handling, and the app data bundle.
# Author:  Abhi Patel
# ==============================================================

fixture_wells <- function() {
  tibble::tibble(
    licence          = c("1", "2", "3", "4"),
    status           = c("Orphan", "Orphan", "Active", "Reclaimed"),
    spud_year_filter = c(1950L, 2010L, 1950L, unknown_year),
    licensee         = c("A", "B", "A", "A")
  )
}

test_that("filter expression has statuses, year range, and optional operators", {
  expr <- well_filter_expr("Orphan", c(1950, 1960))
  expect_equal(expr[[2]][[3]], list("literal", list("Orphan")))
  expect_equal(expr[[3]][[3]][[2]][[3]], 1950)
  expect_length(expr, 3)
  expect_length(well_filter_expr("Orphan", c(1950, 1960), "A"), 4)
})

test_that("filtering applies status, year range, unknown years, and operators", {
  wells <- fixture_wells()
  expect_equal(count_visible(wells, c("Orphan", "Reclaimed"), c(1940, 2000)), 2)
  expect_equal(count_visible(wells, c("Orphan", "Active"), c(1900, 2026), "A"), 2)
  expect_equal(count_visible(wells, character(0), c(1900, 2026)), 0)
})

test_that("a popup stays open only while its well is still shown", {
  wells <- fixture_wells()
  expect_true(popup_still_visible("4", wells, "Reclaimed", c(1900, 2026)))
  expect_false(popup_still_visible("1", wells, "Reclaimed", c(1900, 2026)))
  expect_true(popup_still_visible(NULL, wells, character(0), c(1900, 2026)))
})

test_that("play runs within the selected window, or to the end from a single year", {
  expect_equal(play_window(c(1947, 2006), c(1897, 2026)), c(1947, 2006))
  expect_equal(play_window(c(1990, 1990), c(1897, 2026)), c(1990, 2026))
})

test_that("status counts cover every status and keep unknown-year wells", {
  out <- status_counts(fixture_wells(), c(1940, 2000))
  expect_equal(names(out), names(status_colours))
  expect_equal(unname(out[c("Orphan", "Active", "Reclaimed")]), c(1L, 1L, 1L))
})

test_that("KPI tiles agree with the map count", {
  wells <- tibble::tibble(
    licence          = as.character(1:5),
    status           = c("Orphan", "Inactive", "Abandoned", "Active", "Reclaimed"),
    spud_year_filter = c(1950L, 1960L, 1970L, 1980L, 1990L),
    licensee         = "A"
  )
  sel <- c("Orphan", "Inactive", "Abandoned", "Active")
  kpi <- kpi_values(wells, sel, c(1900, 2026))
  expect_equal(kpi$shown, count_visible(wells, sel, c(1900, 2026)))
  expect_equal(kpi$idle, 2)
})

test_that("histogram covers every year and skips unknown years", {
  h <- drill_histogram(fixture_wells(), c("Orphan", "Active", "Reclaimed"), c(1950, 1952))
  expect_equal(h$year, 1950:1952)
  expect_equal(h$n, c(2L, 0L, 0L))
})

test_that("decade counts cover every decade and status, skipping unknown years", {
  d <- decade_status_counts(fixture_wells(), c(1950, 2010))
  expect_equal(nrow(d), 7 * length(status_colours))
  expect_equal(sum(d$n), 3)
  expect_equal(d$n[d$decade == 1950 & d$status == "Active"], 1L)
})

test_that("status breakdown gives shares that sum to 100", {
  b <- status_breakdown(fixture_wells())
  expect_equal(b$status[1], "Orphan")
  expect_equal(b$pct[b$status == "Orphan"], 50)
  expect_equal(sum(b$pct), 100)
  expect_true(all(status_breakdown(fixture_wells()[0, ])$pct == 0))
})

test_that("app data bundle matches the pipeline", {
  path <- here::here("app", "data", "wells.rds")
  skip_if_not(file.exists(path), "app data not built")
  wells <- readRDS(path)
  expect_equal(nrow(wells), 30651)
  expect_true(all(wells$status %in% names(status_colours)))
  expect_equal(wells$spud_year_filter == unknown_year, is.na(wells$spud_year))
  expect_true(all(grepl("data-licence='", wells$popup, fixed = TRUE)))
})