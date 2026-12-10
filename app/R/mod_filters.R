# ==============================================================
# File:    app/R/mod_filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Sidebar controls: well-status checkboxes with colour
#          swatches and an animated drilled-by year slider.
#          Returns the current selection as a reactive.
# Author:  Abhi Patel
# ==============================================================

mod_filters_ui <- function(id, years) {
  ns <- NS(id)
  statuses <- rev(status_draw_order)
  tagList(
    checkboxGroupInput(
      ns("status"), "Well status",
      choiceNames = lapply(statuses, \(s) tags$span(
        tags$span(class = "swatch", style = paste0("background:", status_colours[[s]])),
        s
      )),
      choiceValues = statuses,
      selected     = statuses
    ),
    sliderInput(
      ns("year"), "Drilled by",
      min = years[1], max = years[2], value = years[2],
      step = 1, sep = "", ticks = FALSE,
      animate = animationOptions(interval = 120)
    )
  )
}

mod_filters_server <- function(id) {
  moduleServer(id, function(input, output, session) {
    reactive(list(
      status = input$status %||% character(0),
      year   = input$year
    ))
  })
}