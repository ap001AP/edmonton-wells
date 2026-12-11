# ==============================================================
# File:    app/R/mod_map.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: The well map. Data is sent to the browser once; filter
#          changes are applied client-side through a map proxy so
#          the map never re-renders or loses its position. An open
#          popup is closed only when its well is filtered out.
#          Flies to camera targets sent by story mode. Reclaimed
#          wells are drawn softer so they recede.
# Author:  Abhi Patel
# ==============================================================

mod_map_ui <- function(id) {
  maplibreOutput(NS(id, "map"), height = "100%")
}

mod_map_server <- function(id, wells, city, filters, open_popup,
                           camera = reactiveVal(NULL)) {
  moduleServer(id, function(input, output, session) {
    output$map <- renderMaplibre({
      maplibre(
        style  = carto_style("dark-matter"),
        center = c(-113.4938, 53.5461),
        zoom   = 8
      ) |>
        add_line_layer(
          id = "city", source = city,
          line_color = "#E8E6E1", line_opacity = 0.6, line_width = 1.2
        ) |>
        add_circle_layer(
          id             = "wells",
          source         = wells,
          circle_color   = match_expr("status",
                                      values = names(status_colours),
                                      stops  = unname(status_colours)),
          circle_radius  = interpolate(property = "zoom",
                                       values = c(7, 14), stops = c(1.5, 7)),
          circle_opacity = match_expr("status",
                                      values  = "Reclaimed",
                                      stops   = 0.45,
                                      default = 0.85),
          popup          = "popup"
        ) |>
        add_navigation_control(position = "bottom-right") |>
        add_fullscreen_control(position = "bottom-right")
    })
    
    observeEvent(filters(), {
      f <- filters()
      if (!popup_still_visible(open_popup(), wells, f$status, f$years, f$operators)) {
        session$sendCustomMessage("close-popups", TRUE)
      }
      maplibre_proxy("map") |>
        set_filter("wells", well_filter_expr(f$status, f$years, f$operators))
    }, ignoreInit = TRUE)
    
    observeEvent(camera(), {
      target <- camera()
      maplibre_proxy("map") |>
        fly_to(center = target$center, zoom = target$zoom)
    }, ignoreNULL = TRUE)
  })
}