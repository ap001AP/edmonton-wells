# ==============================================================
# File:    app/R/mod_filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Sidebar controls: well-status checkboxes with colour
#          swatches and live count badges, and an animated
#          drilled-by year slider. Returns the selection.
# Author:  Abhi Patel
# ==============================================================

mod_filters_ui <- function(id, years) {
  ns <- NS(id)
  statuses <- rev(status_draw_order)
  tagList(
    div(class = "panel-label", "Well status"),
    checkboxGroupInput(
      ns("status"), NULL,
      choiceNames = lapply(statuses, \(s) {
        col <- status_colours[[s]]
        tags$span(
          class = "status-choice",
          tags$span(class = "swatch", style = paste0("background:", col)),
          tags$span(class = "status-name", s),
          tags$span(
            class = paste0("count-badge badge-", tolower(s)),
            style = paste0("background:", col, "33; color:", col),
            textOutput(ns(paste0("n_", s)), inline = TRUE)
          )
        )
      }),
      choiceValues = statuses,
      selected     = statuses
    ),
    div(class = "panel-label", "Drilled by"),
    sliderInput(
      ns("year"), NULL,
      min = years[1], max = years[2], value = years[2],
      step = 1, sep = "", ticks = FALSE,
      animate = animationOptions(interval = 120)
    )
  )
}

mod_filters_server <- function(id, wells) {
  moduleServer(id, function(input, output, session) {
    counts <- reactive(status_counts(wells, input$year))
    
    for (s in names(status_colours)) {
      local({
        status <- s
        output[[paste0("n_", status)]] <- renderText(
          format(counts()[[status]], big.mark = ",")
        )
      })
    }
    
    reactive(list(
      status = input$status %||% character(0),
      year   = input$year
    ))
  })
}