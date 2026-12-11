# ==============================================================
# File:    app/app.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Shiny dashboard: header with live KPI tiles, filter
#          sidebar, the map (wells, new-home permits, story
#          highlights) with story mode and a collapsible insights
#          panel. All numbers are computed from the data and the
#          current filters. Story mode drives the filters and
#          camera through shared reactive values.
# Author:  Abhi Patel
# ==============================================================

library(shiny)
library(bslib)
library(mapgl)
library(sf)

wells   <- readRDS("data/wells.rds")
permits <- readRDS("data/permits.rds")
city    <- readRDS("data/city_boundary.rds")
years   <- range(wells$spud_year, na.rm = TRUE)

read_app_csv <- function(name) {
  read.csv(file.path("data", paste0(name, ".csv")),
           colClasses = c(licence = "character"))
}

home_view <- list(center = c(-113.4938, 53.5461), zoom = 8)

stops <- story_stops(
  anchors     = read_app_csv("story_anchors"),
  metrics     = read.csv("data/headline_metrics.csv"),
  licensees   = read.csv("data/orphans_by_original_licensee.csv"),
  near_status = read.csv("data/homes_near_wells_by_status.csv"),
  year_limits = years
)

highlight_wells <- wells[
  wells$licence %in% unique(unlist(lapply(stops, `[[`, "highlight"))),
  "licence"
]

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
      width   = 320,
      open    = "always",
      bg      = "#131B24",
      padding = c(18, 20),
      gap     = 0,
      class   = "filters-panel",
      div(class = "panel-title", "Filters & analytics"),
      mod_filters_ui("filters", years)
    ),
    card(
      full_screen = TRUE,
      class = "map-card",
      card_body(
        padding = 0,
        class = "map-body",
        mod_map_ui("map"),
        mod_story_ui("story", stops),
        mod_insights_ui("insights")
      )
    )
  )
)

server <- function(input, output, session) {
  preset <- reactiveVal(NULL)
  camera <- reactiveVal(NULL)
  
  filters <- mod_filters_server("filters", wells, preset)
  mod_map_server(
    "map",
    wells           = wells,
    city            = city,
    permits         = permits,
    highlight_wells = highlight_wells,
    filters         = filters,
    open_popup      = reactive(input$map_open_popup),
    camera          = camera
  )
  mod_insights_server("insights", wells, filters)
  mod_story_server("story", stops, preset, camera, years, home_view)
  
  kpis <- reactive({
    f <- filters()
    kpi_values(wells, f$status, f$years, f$operators, f$unknown)
  })
  fmt <- function(x) format(x, big.mark = ",")
  
  output$kpi_shown  <- renderText(fmt(kpis()$shown))
  output$kpi_orphan <- renderText(fmt(kpis()$orphan))
  output$kpi_active <- renderText(fmt(kpis()$active))
  output$kpi_idle   <- renderText(fmt(kpis()$idle))
}

shinyApp(ui, server)