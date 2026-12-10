# ==============================================================
# File:    R/spatial_helpers.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Spatial building blocks: the study region around
#          Edmonton and filtering features to it. All distance
#          work happens in the metric CRS (EPSG:3400).
# Author:  Abhi Patel
# ==============================================================

library(sf)

study_region <- function(centre = edmonton_centre,
                         radius_km = region_radius_km,
                         crs = crs_metric) {
  st_sfc(st_point(c(centre[["lon"]], centre[["lat"]])), crs = crs_display) |>
    st_transform(crs) |>
    st_buffer(radius_km * 1000)
}

filter_to_region <- function(wells, region = study_region()) {
  if (st_crs(wells) != st_crs(region)) {
    stop("wells must be in the metric CRS (EPSG:", crs_metric, ")")
  }
  st_filter(wells, region)
}

centre_point <- function(centre = edmonton_centre, crs = crs_metric) {
  st_sfc(st_point(c(centre[["lon"]], centre[["lat"]])), crs = crs_display) |>
    st_transform(crs)
}

study_region <- function(radius_km = region_radius_km) {
  st_buffer(centre_point(), radius_km * 1000)
}

distance_bands <- c("0-25 m", "25-50 m", "50-100 m", "100-250 m", "250 m+")

distance_band <- function(dist_m) {
  cut(dist_m,
      breaks = c(0, 25, 50, 100, 250, Inf),
      labels = distance_bands,
      right = TRUE, include.lowest = TRUE)
}

nearest_well <- function(permits, wells) {
  if (st_crs(permits) != st_crs(wells)) {
    stop("permits and wells must share the metric CRS (EPSG:", crs_metric, ")")
  }
  idx <- st_nearest_feature(permits, wells)
  permits |>
    mutate(
      nearest_licence = wells$licence[idx],
      nearest_status  = wells$status[idx],
      nearest_dist_m  = as.numeric(st_distance(permits, wells[idx, ], by_element = TRUE)),
      dist_band       = distance_band(nearest_dist_m)
    )
}