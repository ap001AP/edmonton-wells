# ==============================================================
# File:    tests/testthat/test-clean_orphans.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Unit tests for OWA inventory handling: finding the
#          header under a title block, stage mapping, the well
#          filter, and orphan status rules, including wells under
#          OWA care that are not in the inventory (AlphaBow case).
# Author:  Abhi Patel
# ==============================================================

test_that("header row is found beneath a title block", {
  raw <- tibble::tibble(
    ...1 = c("Full Inventory List", NA, "Site Name",      "01-01-002-19W4"),
    ...2 = c(NA,                    NA, "License Number", "(blank)"),
    ...3 = c(NA,                    NA, "Component Type", "Well & Access Road")
  )
  out <- parse_owa_sheet(raw)
  expect_equal(names(out), c("site_name", "license_number", "component_type"))
  expect_equal(nrow(out), 1)
  expect_true(is.na(out$license_number))
})

test_that("a sheet without a header row is rejected", {
  expect_error(parse_owa_sheet(tibble::tibble(...1 = c("a", "b"))))
})

test_that("OWA departments map to life-cycle stages", {
  dept <- c("Intake - Decommissioning", "Decommissioning", "Intake - Environment",
            "Environment", "Closed", "Closed", NA)
  proj <- c("Intake", "Downhole", "Intake", "Environment",
            "RDT/Transferred", "Rec Cert Issued", NA)
  expect_equal(owa_stage(dept, proj), c(
    "Awaiting decommissioning", "Being decommissioned", "Awaiting reclamation",
    "Awaiting reclamation", "Transferred", "Closed", NA
  ))
})

test_that("only licensed well components are kept", {
  owa <- tibble::tibble(
    component_type = c("Well & Access Road", "Well", "Well - Other",
                       "Built Not Drilled Wellsite", "Pipeline Segment",
                       "Well & Access Road"),
    license_number = c("0000001", "0000002", "0000003",
                       "0000004", "0000005", "UNLICENSED"),
    licensee = "EXAMPLE LTD",
    responsible_department = "Environment",
    current_project_type = "Environment"
  )
  expect_equal(clean_owa_wells(owa)$licence, c("0000001", "0000002", "0000003"))
})

test_that("only current orphans turn red; history is kept for all", {
  wells <- tibble::tibble(
    licence = c("A", "B", "C", "D"),
    status  = c("Inactive", "Reclaimed", "Active", "Inactive")
  )
  owa_wells <- tibble::tibble(
    licence   = c("A", "B", "C"),
    owa_stage = c("Awaiting decommissioning", "Closed", "Transferred")
  )
  out <- apply_orphans(wells, owa_wells)
  expect_equal(out$status, c("Orphan", "Reclaimed", "Active", "Inactive"))
  expect_equal(out$owa_history, c(TRUE, TRUE, TRUE, FALSE))
})