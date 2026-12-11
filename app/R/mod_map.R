# ==============================================================
# File:    app/R/mod_map.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: The map: wells, new-home permits (toggleable) and a
#          ring layer for story-mode wells. Data is sent once;
#          filters, layer visibility and highlights are applied
#          through a map proxy. Popups close only when what they
#          describe leaves the map. Flies to story camera targets.
# Author:  Abhi Patel
# ==============================================================

mod_map_ui <- function(id) {
  maplibreOutput(NS(id, "map"), height = "100%")
}

mod_map_server <- function(id, wells, city, permits, highlight_wells,
                           filters, open_popup, camera = reactiveVal(NULL)) {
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
        add_circle_layer(
          id             = "permits",
          source         = permits,
          circle_color   = permit_colour,
          circle_radius  = interpolate(property = "zoom",
                                       values = c(9, 15), stops = c(1.2, 5)),
          circle_opacity = 0.55,
          popup          = "popup",
          visibility     = "none"
        ) |>
        add_circle_layer(
          id                  = "highlight",
          source              = highlight_wells,
          circle_color        = "rgba(0,0,0,0)",
          circle_radius       = 12,
          circle_stroke_color = "#FFFFFF",
          circle_stroke_width = 2.5,
          visibility          = "none"
        ) |>
        add_navigation_control(position = "bottom-right") |>
        add_fullscreen_control(position = "bottom-right")
    })
    
    observeEvent(filters(), {
      f <- filters()
      if (!popup_still_visible(open_popup(), wells, f$status, f$years, f$operators,
                               f$unknown, f$homes)) {
        session$sendCustomMessage("close-popups", TRUE)
      }
      maplibre_proxy("map") |>
        set_filter("wells", well_filter_expr(f$status, f$years, f$operators, f$unknown)) |>
        set_layout_property("permits", "visibility", if (isTRUE(f$homes)) "visible" else "none")
    }, ignoreInit = TRUE)
    
    observeEvent(camera(), {
      target <- camera()
      proxy  <- maplibre_proxy("map") |>
        fly_to(center = target$center, zoom = target$zoom)
      if (length(target$highlight) > 0) {
        proxy |>
          set_filter("highlight", highlight_filter_expr(target$highlight)) |>
          set_layout_property("highlight", "visibility", "visible")
      } else {
        proxy |>
          set_layout_property("highlight", "visibility", "none")
      }
    }, ignoreNULL = TRUE)
  })
}