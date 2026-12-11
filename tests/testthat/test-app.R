# ==============================================================
# File:    tests/testthat/test-app.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Tests the app's single filter definition: browser
#          expressions, R filtering with and without unknown drill
#          years, popup visibility for wells and permits, the play
#          window, badge and KPI counts, histogram, decade and
#          status-breakdown panels, story stops (presets, layers,
#          highlights) built from data, and the app data bundle.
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

fixture_story <- function() {
  story_stops(
    anchors = tibble::tibble(
      id        = c("first_well", "leduc", "redwater", "long_run_1949", "long_run_2017", "secord"),
      licence   = c("X0000428", "B0001534", "0482387", "0000084", "0482387", NA),
      licensee  = c("Geological Survey Of Canada", "Imperial", "Long Run Exploration Ltd.",
                    "Long Run Exploration Ltd.", "Long Run Exploration Ltd.", NA),
      spud_year = c(1897L, 1946L, 2017L, 1949L, 2017L, NA),
      lon       = c(-112.39, -113.7, -113.05, -113.08, -113.05, -113.70),
      lat       = c(54.00, 53.3, 53.86, 53.93, 53.86, 53.53)
    ),
    metrics     = tibble::tibble(metric = "orphan_wells", value = 2503),
    licensees   = tibble::tibble(owa_licensee   = c("LONG RUN EXPLORATION LTD", "OTHER CO"),
                                 orphan_wells   = c(1009, 5),
                                 pct_of_orphans = c(40.3, 0.2)),
    near_status = tibble::tibble(nearest_status = c("Reclaimed", "Abandoned"),
                                 permits        = c(984, 6)),
    year_limits = c(1897, 2026)
  )
}

test_that("filter expression has statuses, year range, and optional operators", {
  expr <- well_filter_expr("Orphan", c(1950, 1960))
  expect_equal(expr[[2]][[3]], list("literal", list("Orphan")))
  expect_equal(expr[[3]][[3]][[2]][[3]], 1950)
  expect_length(expr, 3)
  expect_length(well_filter_expr("Orphan", c(1950, 1960), "A"), 4)
  expect_equal(well_filter_expr("Orphan", c(1950, 1960), include_unknown = FALSE)[[3]][[1]], "all")
})

test_that("filtering applies status, year range, unknown years, and operators", {
  wells <- fixture_wells()
  expect_equal(count_visible(wells, c("Orphan", "Reclaimed"), c(1940, 2000)), 2)
  expect_equal(count_visible(wells, c("Orphan", "Active"), c(1900, 2026), "A"), 2)
  expect_equal(count_visible(wells, character(0), c(1900, 2026)), 0)
  expect_equal(count_visible(wells, c("Orphan", "Reclaimed"), c(1940, 2000),
                             include_unknown = FALSE), 1)
})

test_that("a popup stays open only while its well or permit is still shown", {
  wells <- fixture_wells()
  expect_true(popup_still_visible("4", wells, "Reclaimed", c(1900, 2026)))
  expect_false(popup_still_visible("1", wells, "Reclaimed", c(1900, 2026)))
  expect_true(popup_still_visible(NULL, wells, character(0), c(1900, 2026)))
  expect_true(popup_still_visible("permit:7", wells, character(0), c(1900, 2026), homes = TRUE))
  expect_false(popup_still_visible("permit:7", wells, character(0), c(1900, 2026), homes = FALSE))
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

test_that("story stops are complete and valid", {
  stops <- fixture_story()
  expect_length(stops, 5)
  expect_true(all(vapply(stops, \(s) all(s$status %in% names(status_colours)), logical(1))))
  expect_true(all(vapply(stops, \(s) length(s$center) == 2 && !anyNA(s$center), logical(1))))
})

test_that("story captions, presets, layers and highlights are built from the data", {
  stops <- fixture_story()
  expect_equal(stops[[1]]$title, "1897: The First Well")
  expect_false(stops[[1]]$unknown)
  expect_equal(stops[[1]]$highlight, "X0000428")
  expect_equal(stops[[4]]$title, "Same Company, 68 Years Apart")
  expect_match(stops[[4]]$caption, "1,009")
  expect_equal(stops[[4]]$operators, "Long Run Exploration Ltd.")
  expect_true(stops[[5]]$homes)
  expect_match(stops[[5]]$caption, "984 of 990")
})

test_that("highlight expression lists the story wells as an array", {
  expect_equal(highlight_filter_expr("X0000428")[[3]], list("literal", list("X0000428")))
})

test_that("app data bundle matches the pipeline", {
  path <- here::here("app", "data", "wells.rds")
  skip_if_not(file.exists(path), "app data not built")
  wells <- readRDS(path)
  expect_equal(nrow(wells), 30651)
  expect_true(all(wells$status %in% names(status_colours)))
  expect_equal(wells$spud_year_filter == unknown_year, is.na(wells$spud_year))
  expect_true(all(grepl("data-licence='", wells$popup, fixed = TRUE)))
  
  anchors <- read.csv(here::here("app", "data", "story_anchors.csv"),
                      colClasses = c(licence = "character"))
  expect_equal(nrow(anchors), 6)
  expect_false(anyNA(anchors$lon))
  
  permits <- readRDS(here::here("app", "data", "permits.rds"))
  expect_equal(nrow(permits), 23980)
  expect_true(all(grepl("data-permit='", permits$popup, fixed = TRUE)))
})