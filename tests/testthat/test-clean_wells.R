# ==============================================================
# File:    tests/testthat/test-clean_wells.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Unit tests for ST37 cleaning rules, built from edge
#          cases found while profiling the real data: padded
#          join keys, UTC-shifted dates, undrilled licences,
#          water-named oil companies, and status precedence.
# Author:  Abhi Patel
# ==============================================================

test_that("tidy_text trims padding and turns blanks into NA", {
  df  <- data.frame(a = c(" 0065081", "ABANDONED   ", "  "), b = 1:3)
  out <- tidy_text(df)
  expect_s3_class(out, "tbl_df")
  expect_equal(out$a, c("0065081", "ABANDONED", NA))
  expect_equal(out$b, 1:3)
})

test_that("compact text dates parse correctly", {
  expect_equal(
    parse_compact_date(c("19770815", NA)),
    as.Date(c("1977-08-15", NA))
  )
})

test_that("geodatabase datetimes keep their UTC calendar date", {
  x <- as.POSIXct("1977-08-15 00:00:00", tz = "UTC")
  attr(x, "tzone") <- "America/Edmonton"
  expect_equal(gdb_datetime_to_date(x), as.Date("1977-08-15"))
})

test_that("undrilled licences are dropped and decommissioned wells kept", {
  status <- c("Cancelled", "Issued", "Issued", "Abandoned", "RecCertified")
  spud   <- as.Date(c(NA, NA, "2010-01-01", NA, "1960-05-01"))
  expect_equal(is_drilled(status, spud), c(FALSE, FALSE, TRUE, TRUE, TRUE))
})

test_that("only non-oil-and-gas licensees are excluded", {
  df <- tibble::tibble(Licensee = c(
    "Domestic Water Well",
    "Headwater Exploration Inc.",
    "Tidewater Midstream and Infrastructure Ltd.",
    "Redwater Energy Corp.",
    "Taber Water Disposal Inc."
  ))
  out <- drop_non_oil_gas(df)
  expect_equal(nrow(out), 4)
  expect_false("Domestic Water Well" %in% out$Licensee)
})

test_that("production strings classify by mode, then by type", {
  mode <- c("FLOWING", "Not Applicable", "Not Applicable",
            "SUSPENDED", "ABANDONED ZONE", "Not Applicable")
  type <- c("Not Applicable", "INJECTION", "Not Applicable",
            "Not Applicable", "Not Applicable", "OBSERVATION")
  expect_equal(
    classify_string(mode, type),
    c("Active", "Active", "Other", "Inactive", "Abandoned", "Active")
  )
})

test_that("a well's status follows its most active production string", {
  prod <- tibble::tribble(
    ~Well_Licence_Number, ~Status_Mode,              ~Status_Type,
    "A",                  "ABANDONED ZONE",          "Not Applicable",
    "A",                  "PUMPING",                 "Not Applicable",
    "B",                  "ABANDONED ZONE",          "Not Applicable",
    "B",                  "SUSPENDED",               "Not Applicable",
    "C",                  "ABANDONED",               "Not Applicable",
    "C",                  "ABANDONED & WHIPSTOCKED", "Not Applicable",
    "D",                  "Not Applicable",          "Not Applicable"
  )
  out <- summarise_string_status(prod)
  expect_equal(
    out$string_status[match(c("A", "B", "C", "D"), out$Well_Licence_Number)],
    c("Active", "Inactive", "Abandoned", "Other")
  )
})

test_that("licence mapping handles case, closed and open licences", {
  licence <- c("RecExempt", "RecCertified", "Abandoned", "Suspension",
               "Re-Entered", "Re-entered", "Issued", "Amended")
  strings <- c(NA, NA, NA, NA, "Active", "Active", NA, "Inactive")
  out <- assign_well_status(licence, strings)
  expect_equal(out, c("Reclaimed", "Reclaimed", "Abandoned", "Inactive",
                      "Active", "Active", "Other", "Inactive"))
  expect_true(all(out %in% well_statuses))
})

test_that("tidy_text keeps spatial data spatial", {
  sf_df <- sf::st_sf(
    a = " x ",
    geometry = sf::st_sfc(sf::st_point(c(0, 0)), crs = crs_metric)
  )
  out <- tidy_text(sf_df)
  expect_s3_class(out, "sf")
  expect_equal(out$a, "x")
})