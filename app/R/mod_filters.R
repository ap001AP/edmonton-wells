# ==============================================================
# File:    app/R/mod_filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Sidebar controls: status checkboxes with live count
#          badges, a drilled-year histogram over a range slider
#          with play/pause, operator search, Clear filters, and
#          GeoJSON download of the filtered wells.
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
    div(class = "panel-label", "Drilled year range"),
    uiOutput(ns("hist")),
    sliderInput(
      ns("years"), NULL,
      min = years[1], max = years[2], value = years,
      step = 1, sep = "", ticks = FALSE
    ),
    actionButton(ns("play"), "Play", icon = icon("play"), class = "btn-play"),
    div(class = "panel-label", "Operator / licensee"),
    selectizeInput(
      ns("operators"), NULL, choices = NULL, multiple = TRUE,
      options = list(placeholder = "All operators (e.g. Long Run Exploration Ltd.)")
    ),
    div(
      class = "filter-actions",
      actionButton(ns("clear"), "Clear filters", icon = icon("xmark")),
      downloadButton(ns("download"), "Download GeoJSON")
    )
  )
}

mod_filters_server <- function(id, wells) {
  moduleServer(id, function(input, output, session) {
    all_statuses <- rev(status_draw_order)
    year_limits  <- range(wells$spud_year, na.rm = TRUE)
    
    op_counts  <- sort(table(wells$licensee), decreasing = TRUE)
    op_choices <- setNames(
      names(op_counts),
      paste0(names(op_counts), " (", format(as.integer(op_counts), big.mark = ","), ")")
    )
    updateSelectizeInput(session, "operators", choices = op_choices, server = TRUE)
    
    state <- reactive(list(
      status    = input$status %||% character(0),
      years     = input$years,
      operators = input$operators %||% character(0)
    ))
    
    counts <- reactive(status_counts(wells, state()$years, state()$operators))
    
    for (s in names(status_colours)) {
      local({
        status <- s
        output[[paste0("n_", status)]] <- renderText(
          format(counts()[[status]], big.mark = ",")
        )
      })
    }
    
    output$hist <- renderUI({
      h        <- drill_histogram(wells, state()$status, year_limits, state()$operators)
      peak     <- max(h$n, 1)
      in_range <- h$year >= state()$years[1] & h$year <= state()$years[2]
      div(
        class = "hist-bars",
        lapply(seq_len(nrow(h)), \(i) span(
          class = if (in_range[i]) "bar in" else "bar",
          style = sprintf("height:%.1f%%", 100 * h$n[i] / peak),
          title = paste0(h$year[i], ": ", h$n[i], " wells")
        ))
      )
    })
    
    playing <- reactiveVal(FALSE)
    
    set_play_button <- function(on) {
      updateActionButton(session, "play",
                         label = if (on) "Pause" else "Play",
                         icon  = icon(if (on) "pause" else "play"))
    }
    
    observeEvent(input$play, {
      if (!playing() && input$years[2] >= year_limits[2]) {
        updateSliderInput(session, "years", value = c(input$years[1], input$years[1]))
      }
      playing(!playing())
      set_play_button(playing())
    })
    
    observe({
      req(playing())
      invalidateLater(120)
      yrs <- isolate(input$years)
      if (yrs[2] >= year_limits[2]) {
        playing(FALSE)
        set_play_button(FALSE)
      } else {
        updateSliderInput(session, "years", value = c(yrs[1], yrs[2] + 1))
      }
    })
    
    observeEvent(input$clear, {
      playing(FALSE)
      set_play_button(FALSE)
      updateCheckboxGroupInput(session, "status", selected = all_statuses)
      updateSliderInput(session, "years", value = year_limits)
      updateSelectizeInput(session, "operators", choices = op_choices,
                           selected = character(0), server = TRUE)
    })
    
    output$download <- downloadHandler(
      filename = function() paste0("edmonton-wells-", Sys.Date(), ".geojson"),
      content  = function(file) {
        out <- filter_wells(wells, state()$status, state()$years, state()$operators)
        sf::st_write(out[, c("licence", "licensee", "status", "spud_year")],
                     file, driver = "GeoJSON", quiet = TRUE)
      }
    )
    
    state
  })
}