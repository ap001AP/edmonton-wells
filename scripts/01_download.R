# ==============================================================
# File:    scripts/01_download.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Downloads City of Edmonton inputs: new-home building
#          permits and the corporate boundary. Verifies the
#          permit download is complete against the API count.
#          ST37 and OWA files are downloaded manually; see
#          data/README.md.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

coe_dir <- file.path(paths$raw, "coe")
dir.create(coe_dir, showWarnings = FALSE, recursive = TRUE)

expected <- soda_count(coe_datasets$permits, new_home_where)
permits_raw <- soda_get_all(coe_datasets$permits, permit_fields, new_home_where)

if (nrow(permits_raw) != expected) {
  stop("Permit download incomplete: got ", nrow(permits_raw), ", expected ", expected)
}
if (anyDuplicated(permits_raw$row_id)) {
  stop("Duplicate permit rows in download: check paging")
}

write.csv(permits_raw, file.path(coe_dir, "permits_new_homes.csv"), row.names = FALSE)

request(paste0(coe_portal, "/api/geospatial/", coe_datasets$boundary)) |>
  req_url_query(method = "export", format = "GeoJSON") |>
  req_perform(path = file.path(coe_dir, "city_boundary.geojson"))

message("Downloaded ", nrow(permits_raw), " new-home permits on ", Sys.Date())