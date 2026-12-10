# ==============================================================
# File:    R/clean_orphans.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Reads the Orphan Well Association inventory export,
#          keeps licensed wells, assigns each an OWA life-cycle
#          stage, and applies orphan status to the well layer.
#          A well is a current orphan when its OWA department
#          is anything other than Closed.
# Author:  Abhi Patel
# ==============================================================

library(dplyr)

owa_stage_levels <- c(
  "Awaiting decommissioning", "Being decommissioned",
  "Awaiting reclamation", "Closed", "Transferred"
)

owa_current_stages <- c(
  "Awaiting decommissioning", "Being decommissioned", "Awaiting reclamation"
)

parse_owa_sheet <- function(raw) {
  header_row <- which(raw[[1]] == "Site Name")
  if (length(header_row) != 1) {
    stop("Expected exactly one 'Site Name' header row, found ", length(header_row))
  }
  out <- raw[-seq_len(header_row), ]
  names(out) <- unlist(raw[header_row, ])
  out |>
    janitor::clean_names() |>
    mutate(across(everything(), \(x) na_if(na_if(trimws(x), ""), "(blank)")))
}

read_owa_sheet <- function(path, sheet = "Full Inventory") {
  readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text") |>
    suppressMessages() |>
    parse_owa_sheet()
}

owa_stage <- function(department, project_type) {
  case_when(
    department == "Intake - Decommissioning"                ~ "Awaiting decommissioning",
    department == "Decommissioning"                         ~ "Being decommissioned",
    department %in% c("Intake - Environment", "Environment") ~ "Awaiting reclamation",
    department == "Closed" & project_type == "RDT/Transferred" ~ "Transferred",
    department == "Closed"                                  ~ "Closed",
    .default = NA_character_
  )
}

clean_owa_wells <- function(owa) {
  owa |>
    filter(grepl("^Well", component_type), license_number != "UNLICENSED") |>
    transmute(
      licence          = license_number,
      owa_licensee     = licensee,
      owa_department   = responsible_department,
      owa_project_type = current_project_type,
      owa_stage        = owa_stage(responsible_department, current_project_type)
    )
}

apply_orphans <- function(wells, owa_wells) {
  wells |>
    left_join(owa_wells, by = "licence") |>
    mutate(
      owa_history = !is.na(owa_stage),
      status      = if_else(owa_stage %in% owa_current_stages, "Orphan", status)
    )
}