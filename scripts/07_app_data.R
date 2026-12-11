# ==============================================================
# File:    scripts/07_app_data.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Writes compact, display-ready data for the Shiny app:
#          wells (lat/long, licence-tagged popups, filter year,
#          draw order), new-home permits 2018-2023 (permit-tagged
#          popups without street addresses, nearest-well status
#          shown as a coloured pill), story-mode anchor points,
#          and copies the shared palette into the app.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

draw_order <- c("Reclaimed", "Other", "Abandoned", "Active", "Inactive", "Orphan")

status_pill <- function(status, label = toupper(status)) {
  col <- status_colours[status]
  paste0(
    "<span class='pill pill-", tolower(status),
    "' style='background:", col, "33; color:", col, "'>", label, "</span>"
  )
}

wells_app <- st_read(file.path(paths$processed, "wells_capital_region.gpkg"), quiet = TRUE) |>
  st_transform(crs_display) |>
  mutate(
    spud_year        = as.integer(format(spud_date, "%Y")),
    spud_year_filter = coalesce(spud_year, 0L),
    popup = paste0(
      "<div class='popup' data-licence='", licence, "'>",
      "<div class='popup-title'>", licensee, "</div>",
      "<div class='popup-row'>Status: ",
      status_pill(status, paste0(
        toupper(status),
        ifelse(is.na(owa_stage), "", paste0(" (", owa_stage, ")"))
      )),
      "</div>",
      "<div class='popup-row'>Drilled: <b>",
      ifelse(is.na(spud_date), "unknown", format(spud_date, "%Y-%m-%d")), "</b></div>",
      "<div class='popup-row'>Licence: <b>", licence, "</b> &middot; ", location, "</div>",
      "</div>"
    )
  ) |>
  select(licence, licensee, status, spud_year, spud_year_filter, popup) |>
  arrange(match(status, draw_order))

permits_source <- st_read(file.path(paths$processed, "permits_new_homes.gpkg"), quiet = TRUE)

permits_app <- permits_source |>
  filter(period == "Analysis window") |>
  st_transform(crs_display) |>
  mutate(
    hood  = tools::toTitleCase(tolower(coalesce(neighbourhood, "unknown"))),
    popup = paste0(
      "<div class='popup' data-permit='", row_id, "'>",
      "<div class='popup-title'>New Home Permit</div>",
      "<div class='popup-row'>Issued: <b>", format(issue_date, "%Y-%m-%d"), "</b> &middot; ",
      units_added, ifelse(units_added == 1, " unit", " units"), "</div>",
      "<div class='popup-row'>Nearest well: <b>", round(nearest_dist_m), " m</b> ",
      status_pill(nearest_status), "</div>",
      "<div class='popup-row'>Neighbourhood: <b>", hood, "</b></div>",
      "</div>"
    )
  ) |>
  select(row_id, popup)

if (anyNA(permits_source$nearest_status[permits_source$period == "Analysis window"])) {
  stop("Some 2018-2023 permits have no nearest-well status")
}

anchor_licences <- c(
  first_well    = "X0000428",
  leduc         = "B0001534",
  redwater      = "0482387",
  long_run_1949 = "0000084",
  long_run_2017 = "0482387"
)

anchor_wells <- wells_app[wells_app$licence %in% anchor_licences, ]
missing <- setdiff(anchor_licences, anchor_wells$licence)
if (length(missing) > 0) stop("Story anchor wells not found: ", paste(missing, collapse = ", "))

anchor_xy <- st_coordinates(anchor_wells)
licence_anchors <- tibble::tibble(
  id      = names(anchor_licences),
  licence = unname(anchor_licences)
) |>
  left_join(
    tibble::tibble(
      licence   = anchor_wells$licence,
      licensee  = anchor_wells$licensee,
      spud_year = anchor_wells$spud_year,
      lon       = anchor_xy[, "X"],
      lat       = anchor_xy[, "Y"]
    ),
    by = "licence"
  )

secord_xy <- permits_source |>
  filter(neighbourhood == "SECORD", period == "Analysis window", nearest_dist_m <= 100) |>
  st_transform(crs_display) |>
  st_union() |>
  st_centroid() |>
  st_coordinates()

story_anchors <- bind_rows(
  licence_anchors,
  tibble::tibble(
    id = "secord", licence = NA_character_, licensee = NA_character_,
    spud_year = NA_integer_, lon = secord_xy[1, "X"], lat = secord_xy[1, "Y"]
  )
)

city_app <- st_read(file.path(paths$processed, "city_boundary.gpkg"), quiet = TRUE) |>
  st_transform(crs_display) |>
  st_cast("MULTILINESTRING")

dir.create(file.path(paths$app_data), showWarnings = FALSE, recursive = TRUE)
saveRDS(wells_app,   file.path(paths$app_data, "wells.rds"))
saveRDS(permits_app, file.path(paths$app_data, "permits.rds"))
saveRDS(city_app,    file.path(paths$app_data, "city_boundary.rds"))
write.csv(story_anchors, file.path(paths$app_data, "story_anchors.csv"), row.names = FALSE)

dir.create(here::here("app", "R"), showWarnings = FALSE)
file.copy(here::here("R", "palette.R"), here::here("app", "R", "palette.R"), overwrite = TRUE)

message("App data: ", nrow(wells_app), " wells, ", nrow(permits_app), " permits, ",
        nrow(story_anchors), " story anchors")