# ==============================================================
# File:    app/app.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Shiny dashboard: header with live KPI tiles, filter
#          sidebar (status, year range, operator), the well map,
#          and a floating insights panel. All numbers are
#          computed from the data and the current filters.
#          Static assets are cache-busted; busy indicators are
#          off because every output updates in milliseconds.
# Author:  Abhi Patel
# ==============================================================

library(shiny)
library(bslib)
library(mapgl)
library(sf)

wells <- readRDS("data/wells.rds")
city  <- readRDS("data/city_boundary.rds")
years <- range(wells$spud_year, na.rm = TRUE)

asset <- function(file) {
  paste0(file, "?v=", as.integer(file.mtime(file.path("www", file))))
}

kpi_tile <- function(id, label, class) {
  div(
    class = paste("kpi", class),
    div(class = "kpi-label", label),
    div(class = "kpi-value", textOutput(id, inline = TRUE))
  )
}

header_bar <- div(
  class = "app-header",
  div(
    class = "app-title",
    h1("Edmonton Wells Monitor"),
    div(class = "app-subtitle",
        "Wells Under the City \u00b7 Geospatial Analytics & Infrastructure Dashboard")
  ),
  div(
    class = "kpi-row",
    kpi_tile("kpi_shown",  "Wells shown",          "kpi-neutral"),
    kpi_tile("kpi_orphan", "Orphan wells",         "kpi-orphan"),
    kpi_tile("kpi_active", "Active wells",         "kpi-active"),
    kpi_tile("kpi_idle",   "Inactive / abandoned", "kpi-idle")
  ),
  div(class = "data-pill", span(class = "dot"), "Data: Dec 2026")
)

ui <- page_fillable(
  theme = bs_theme(
    version   = 5,
    bg        = "#0E141B",
    fg        = "#E6EAF0",
    primary   = "#4C8DF6",
    base_font = font_google("Inter")
  ),
  padding = 0,
  gap = 0,
  useBusyIndicators(spinners = FALSE, pulse = FALSE, fade = FALSE),
  tags$head(
    tags$link(rel = "stylesheet", href = asset("styles.css")),
    tags$script(src = asset("app.js"))
  ),
  header_bar,
  layout_sidebar(
    border = FALSE,
    sidebar = sidebar(
      width = 320,
      class = "filters-panel",
      div(class = "panel-title", "Filters & analytics"),
      mod_filters_ui("filters", years),
      hr(),
      div(class = "panel-label", "Data source"),
      p(class = "caption",
        "Alberta Energy Regulator ST37 and Orphan Well Association (Dec 2026). ",
        "Not affiliated with the City of Edmonton or the AER.")
    ),
    card(
      full_screen = TRUE,
      class = "map-card",
      card_body(
        padding = 0,
        class = "map-body",
        mod_map_ui("map"),
        mod_insights_ui("insights")
      )
    )
  )
)

server <- function(input, output, session) {
  filters <- mod_filters_server("filters", wells)
  mod_map_server("map", wells, city, filters,
                 open_popup = reactive(input$map_open_popup))
  mod_insights_server("insights", wells, filters)
  
  kpis <- reactive({
    f <- filters()
    kpi_values(wells, f$status, f$years, f$operators)
  })
  fmt <- function(x) format(x, big.mark = ",")
  
  output$kpi_shown  <- renderText(fmt(kpis()$shown))
  output$kpi_orphan <- renderText(fmt(kpis()$orphan))
  output$kpi_active <- renderText(fmt(kpis()$active))
  output$kpi_idle   <- renderText(fmt(kpis()$idle))
}

shinyApp(ui, server)