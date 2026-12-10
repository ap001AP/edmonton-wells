# ==============================================================
# File:    scripts/07_app_data.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Writes compact, display-ready data for the Shiny app
#          (lat/long, popup HTML tagged with the well's licence,
#          filter year, draw order) and copies the shared palette
#          into the app so the deployed bundle is self-contained.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

draw_order <- c("Reclaimed", "Other", "Abandoned", "Active", "Inactive", "Orphan")

wells_app <- st_read(file.path(paths$processed, "wells_capital_region.gpkg"), quiet = TRUE) |>
  st_transform(crs_display) |>
  mutate(
    spud_year        = as.integer(format(spud_date, "%Y")),
    spud_year_filter = coalesce(spud_year, 0L),
    popup = paste0(
      "<div class='popup' data-licence='", licence, "'>",
      "<div class='popup-title'>", licensee, "</div>",
      "<div class='popup-row'>Status: <span class='pill pill-", tolower(status),
      "' style='background:", status_colours[status], "33; color:", status_colours[status], "'>",
      toupper(status),
      ifelse(is.na(owa_stage), "", paste0(" (", owa_stage, ")")),
      "</span></div>",
      "<div class='popup-row'>Drilled: <b>",
      ifelse(is.na(spud_date), "unknown", format(spud_date, "%Y-%m-%d")), "</b></div>",
      "<div class='popup-row'>Licence: <b>", licence, "</b> &middot; ", location, "</div>",
      "</div>"
    )
  ) |>
  select(licence, licensee, status, spud_year, spud_year_filter, popup) |>
  arrange(match(status, draw_order))

city_app <- st_read(file.path(paths$processed, "city_boundary.gpkg"), quiet = TRUE) |>
  st_transform(crs_display) |>
  st_cast("MULTILINESTRING")

dir.create(file.path(paths$app_data), showWarnings = FALSE, recursive = TRUE)
saveRDS(wells_app, file.path(paths$app_data, "wells.rds"))
saveRDS(city_app,  file.path(paths$app_data, "city_boundary.rds"))

dir.create(here::here("app", "R"), showWarnings = FALSE)
file.copy(here::here("R", "palette.R"), here::here("app", "R", "palette.R"), overwrite = TRUE)

message("App data: ", nrow(wells_app), " wells, ",
        round(file.size(file.path(paths$app_data, "wells.rds")) / 1e6, 1), " MB")