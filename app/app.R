# ==============================================================
# File:    app/app.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Shiny dashboard (v1): map of oil and gas wells around
#          Edmonton with status filters, an animated drilled-by
#          slider, and a live count of wells shown.
# Author:  Abhi Patel
# ==============================================================

library(shiny)
library(bslib)
library(mapgl)
library(sf)

wells <- readRDS("data/wells.rds")
city  <- readRDS("data/city_boundary.rds")
years <- range(wells$spud_year, na.rm = TRUE)

ui <- page_sidebar(
  title = "Wells Under the City",
  theme = bs_theme(
    version   = 5,
    bg        = "#15171A",
    fg        = "#E8E6E1",
    primary   = "#1D9E75",
    base_font = font_google("Inter")
  ),
  tags$head(tags$link(rel = "stylesheet", href = "styles.css")),
  sidebar = sidebar(
    width = 300,
    mod_filters_ui("filters", years),
    hr(),
    div(class = "well-count",
        textOutput("count", inline = TRUE),
        span(class = "well-count-label", " wells shown")),
    hr(),
    p(class = "caption",
      "Oil and gas wells within 100 km of Edmonton. ",
      "Sources: Alberta Energy Regulator ST37 and Orphan Well Association, December 2026.")
  ),
  card(
    full_screen = TRUE,
    card_body(padding = 0, mod_map_ui("map"))
  )
)

server <- function(input, output, session) {
  filters <- mod_filters_server("filters")
  mod_map_server("map", wells, city, filters)
  
  output$count <- renderText({
    format(count_visible(wells, filters()$status, filters()$year), big.mark = ",")
  })
}

shinyApp(ui, server)