# ==============================================================
# File:    R/clean_wells.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Cleaning rules for AER ST37 well data: text tidying,
#          date parsing, drilled-well filter, non-oil-and-gas
#          exclusions, and the mapping from raw AER status codes
#          to the project's well-status vocabulary.
# Author:  Abhi Patel
# ==============================================================

library(dplyr)

excluded_licensees <- c(
  "Domestic Water Well",
  "Alberta Environment-Water Management",
  "Camfield Groundwater Services Ltd."
)

active_modes <- c(
  "FLOWING", "PUMPING", "GAS LIFT", "TESTING", "DRILLING AND COMPLETING"
)

in_use_types <- c(
  "INJECTION", "STEAM ASSIS GRAVITY DRAIN", "CYCLICAL", "DISPOSAL",
  "STORAGE", "SOURCE", "OBSERVATION", "LINKED TO A CAVERN",
  "INDUSTRIAL", "FARM", "TRAINING"
)

inactive_modes <- c(
  "SUSPENDED", "CLOSED", "DRILLED AND CASED", "TEST COMPLETED",
  "POTENTIAL", "PRESET"
)

abandoned_modes <- c(
  "ABANDONED", "ABANDONED ZONE", "ABANDONED & WHIPSTOCKED",
  "ABANDONED & RE-ENTERED", "JUNKED & ABANDONED"
)

drilled_licence_statuses <- c("abandoned", "reccertified", "recexempt", "suspension")
open_licence_statuses    <- c("issued", "amended", "re-entered")

tidy_text <- function(df) {
  if (!inherits(df, "sf")) df <- as_tibble(df)
  mutate(df, across(where(is.character), \(x) na_if(trimws(x), "")))
}

parse_compact_date <- function(x) {
  as.Date(x, format = "%Y%m%d")
}

gdb_datetime_to_date <- function(x) {
  as.Date(x, tz = "UTC")
}

is_drilled <- function(licence_status, spud_date) {
  status <- tolower(licence_status)
  status != "cancelled" &
    (!is.na(spud_date) | status %in% drilled_licence_statuses)
}

drop_non_oil_gas <- function(df) {
  filter(df, !Licensee %in% excluded_licensees)
}

classify_string <- function(mode, type) {
  case_when(
    mode %in% active_modes                          ~ "Active",
    mode == "Not Applicable" & type %in% in_use_types ~ "Active",
    mode %in% inactive_modes                        ~ "Inactive",
    mode %in% abandoned_modes                       ~ "Abandoned",
    .default = "Other"
  )
}

summarise_string_status <- function(prod) {
  prod |>
    mutate(string_class = classify_string(Status_Mode, Status_Type)) |>
    group_by(Well_Licence_Number) |>
    summarise(
      string_status = case_when(
        any(string_class == "Active")    ~ "Active",
        any(string_class == "Inactive")  ~ "Inactive",
        all(string_class == "Abandoned") ~ "Abandoned",
        .default = "Other"
      ),
      .groups = "drop"
    )
}

assign_well_status <- function(licence_status, string_status) {
  status <- tolower(licence_status)
  case_when(
    status %in% c("reccertified", "recexempt")                ~ "Reclaimed",
    status == "abandoned"                                     ~ "Abandoned",
    status == "suspension"                                    ~ "Inactive",
    status %in% open_licence_statuses & !is.na(string_status) ~ string_status,
    .default = "Other"
  )
}