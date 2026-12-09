# ==============================================================
# File:    scripts/02_clean_wells.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Builds the cleaned Capital Region well layer from AER
#          ST37: drilled oil and gas wells within 100 km of
#          Edmonton, one row per licence, with a standardized
#          status. Prints the cleaning funnel and status mix.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

gdb <- file.path(paths$raw, "st37", "st37_wells.gdb")
funnel <- c()

surface <- st_read(gdb, "ST37_Surface_Hole_NAD83_10TM_AEP_Forest", quiet = TRUE) |>
  st_transform(crs_metric) |>
  tidy_text()
st_geometry(surface) <- "geometry"
funnel["all licences"] <- nrow(surface)

wells <- surface |>
  mutate(
    spud_date           = parse_compact_date(Spud_Date),
    licence_status_date = as.Date(Licence_Status_Date, format = "%m/%d/%Y")
  ) |>
  filter(is_drilled(Licence_Status, spud_date))
funnel["drilled"] <- nrow(wells)

wells <- drop_non_oil_gas(wells)
funnel["oil and gas"] <- nrow(wells)

wells <- filter_to_region(wells)
funnel["within 100 km"] <- nrow(wells)

prod <- st_read(gdb, "ST37_Production_String_NAD83_10TM_AEP_Forest", quiet = TRUE) |>
  st_drop_geometry() |>
  tidy_text() |>
  semi_join(st_drop_geometry(wells), by = "Well_Licence_Number")

wells <- wells |>
  left_join(summarise_string_status(prod), by = "Well_Licence_Number") |>
  mutate(status = assign_well_status(Licence_Status, string_status)) |>
  select(
    licence        = Well_Licence_Number,
    licensee       = Licensee,
    licensee_id    = Licensee_BA_ID,
    licence_status = Licence_Status,
    licence_status_date,
    spud_date,
    string_status,
    status,
    category       = Energy_Devlpmt_Category_Type,
    location       = Licence_Surface_Location_Label
  )

agent <- validate_wells(wells)
export_report(agent, filename = file.path(paths$reports, "validation_wells.html"))
if (!all_passed(agent)) {
  stop("Well validation failed: see reports/validation_wells.html")
}

other_share <- mean(wells$status == "Other")
if (other_share > 0.02) {
  stop("Unclassified wells above 2%: ", round(100 * other_share, 1), "%")
}

st_write(wells, file.path(paths$processed, "wells_capital_region.gpkg"),
         delete_dsn = TRUE, quiet = TRUE)

print(funnel)
wells |>
  st_drop_geometry() |>
  count(status, sort = TRUE) |>
  mutate(pct = round(100 * n / sum(n), 1)) |>
  print()