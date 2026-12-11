# ==============================================================
# File:    tests/testthat/test-metrics.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Runs every SQL file against a small in-memory DuckDB
#          with hand-calculated answers: shares, ratios, empty
#          distance bands, cumulative totals, parameters,
#          exclusion of incomplete permit years, nearest-well
#          status for nearby homes, and the recent-orphan share
#          against its all-wells baseline.
# Author:  Abhi Patel
# ==============================================================

local_test_db <- function(env = parent.frame()) {
  con <- DBI::dbConnect(duckdb::duckdb())
  withr::defer(DBI::dbDisconnect(con, shutdown = TRUE), envir = env)
  
  wells <- tibble::tibble(
    licence      = as.character(1:6),
    status       = c("Active", "Inactive", "Orphan", "Orphan", "Reclaimed", "Abandoned"),
    spud_date    = as.Date(c("2010-01-01", "1990-01-01", "2005-06-01",
                             "1955-01-01", "1950-01-01", NA)),
    owa_stage    = c(NA, NA, "Awaiting decommissioning", "Awaiting reclamation", "Closed", NA),
    owa_history  = c(FALSE, FALSE, TRUE, TRUE, TRUE, FALSE),
    owa_licensee = c(NA, NA, "FAILED CO", "FAILED CO", "OTHER CO", NA),
    in_city      = c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE)
  )
  permits <- tibble::tibble(
    row_id         = as.character(1:5),
    period         = c(rep("Analysis window", 4), "Incomplete"),
    neighbourhood  = c("SECORD", "SECORD", "ROSENTHAL", "MAPLE", "SECORD"),
    units_added    = c(1L, 2L, 1L, 4L, 10L),
    nearest_dist_m = c(10, 60, 90, 300, 5),
    nearest_status = c("Reclaimed", "Reclaimed", "Abandoned", "Reclaimed", "Reclaimed"),
    dist_band      = as.character(distance_band(c(10, 60, 90, 300, 5)))
  )
  load_tables(con, wells, permits)
  con
}

test_that("status counts and shares are correct", {
  out <- run_sql(local_test_db(), "well_status_counts")
  expect_equal(out$wells[out$status == "Orphan"], 2)
  expect_equal(out$pct[out$status == "Orphan"], 33.3)
})

test_that("idle-to-active ratio counts inactive and orphan wells", {
  expect_equal(run_sql(local_test_db(), "idle_vs_active")$ratio, 3)
})

test_that("distance bands include empty bands and cumulate correctly", {
  out <- run_sql(local_test_db(), "homes_by_distance")
  expect_equal(out$permits, c(1, 0, 2, 0, 1))
  expect_equal(out$units, c(1, 0, 3, 0, 4))
  expect_equal(out$cumulative_units, c(1, 1, 4, 4, 8))
})

test_that("distance parameter works and incomplete years are excluded", {
  con <- local_test_db()
  expect_equal(unlist(run_sql(con, "homes_within_distance", list(100))), c(permits = 3, units = 4))
  expect_equal(unlist(run_sql(con, "homes_within_distance", list(50))),  c(permits = 1, units = 1))
})

test_that("neighbourhood ranking respects the distance limit", {
  out <- run_sql(local_test_db(), "homes_near_wells_by_neighbourhood", list(100))
  expect_equal(out$neighbourhood, c("SECORD", "ROSENTHAL"))
  expect_equal(out$closest_m, c(10, 90))
})

test_that("nearby homes are broken down by the status of their nearest well", {
  out <- run_sql(local_test_db(), "homes_near_wells_by_status", list(100))
  expect_equal(out$nearest_status, c("Reclaimed", "Abandoned"))
  expect_equal(out$units, c(3, 1))
})

test_that("in-city, orphan stage and licensee queries are correct", {
  con <- local_test_db()
  expect_equal(sum(run_sql(con, "wells_in_city")$wells), 3)
  expect_equal(sum(run_sql(con, "orphan_stages")$wells), 3)
  expect_equal(run_sql(con, "orphans_by_original_licensee")$pct_of_orphans, 100)
})

test_that("orphans are grouped by the decade they were drilled", {
  out <- run_sql(local_test_db(), "orphans_by_decade")
  expect_equal(out$decade, c(1950, 2000))
  expect_equal(out$pct, c(50, 50))
})

test_that("recent-orphan share is reported next to the all-wells baseline", {
  out <- run_sql(local_test_db(), "orphans_recent_share", list(2000))
  expect_equal(out$pct_orphans_recent, 50)
  expect_equal(out$pct_all_recent, 40)
})

test_that("headline metrics assemble from the queries", {
  out <- headline_metrics(local_test_db())
  expect_equal(out$value, c(6, 2, 3, 3, 4, 3, 50, 40))
})