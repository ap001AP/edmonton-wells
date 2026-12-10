# ==============================================================
# File:    R/coe_api.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Paged access to the City of Edmonton open data portal
#          (Socrata SODA API), plus the dataset IDs and the
#          download filter for new-home building permits.
# Author:  Abhi Patel
# ==============================================================

library(httr2)

coe_portal <- "https://data.edmonton.ca"

coe_datasets <- list(
  permits  = "24uj-dj8v",
  boundary = "qqvh-dp5m"
)

permit_fields <- c(
  "row_id", "permit_number", "issue_date", "year", "job_category",
  "building_type", "work_type", "units_added", "floor_area",
  "construction_value", "address", "zoning",
  "neighbourhood_numberr", "neighbourhood", "latitude", "longitude"
)

new_home_where <- "work_type = '(01) Building - New' AND units_added > 0"

soda_request <- function(id, query = list()) {
  request(paste0(coe_portal, "/resource/", id, ".json")) |>
    req_url_query(!!!query) |>
    req_retry(max_tries = 3) |>
    req_perform() |>
    resp_body_json(simplifyVector = TRUE) |>
    tibble::as_tibble()
}

soda_count <- function(id, where) {
  as.integer(soda_request(id, list(`$select` = "count(*) AS n", `$where` = where))$n)
}

soda_get_all <- function(id, select, where, page_size = 10000) {
  pages  <- list()
  offset <- 0
  repeat {
    page <- soda_request(id, list(
      `$select` = paste(select, collapse = ","),
      `$where`  = where,
      `$order`  = ":id",
      `$limit`  = page_size,
      `$offset` = offset
    ))
    if (nrow(page) == 0) break
    pages[[length(pages) + 1]] <- page
    if (nrow(page) < page_size) break
    offset <- offset + page_size
  }
  dplyr::bind_rows(pages)
}

complete_schema <- function(df, fields) {
  missing <- setdiff(fields, names(df))
  df[missing] <- NA_character_
  df[fields]
}