# ==============================================================
# File:    app/R/mod_filters.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Sidebar filter sections, in order: status checkboxes
#          with live count badges; drilled-year histogram, range
#          slider and play/pause; operator search; map layer
#          switches (new homes, unknown drill years); data source
#          with Clear filters and GeoJSON download. Applies filter
#          presets sent by story mode.
# Author:  Abhi Patel
# ==============================================================

mod_filters_ui <- function(id, years) {
  ns <- NS(id)
  statuses <- rev(status_draw_order)
  tagList(
    div(
      class = "filter-section",
      div(class = "panel-label", "Well status"),
      checkboxGroupInput(
        ns("status"), NULL, width = "100%",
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
      )
    ),
    div(
      class = "filter-section",
      div(
        class = "section-head",
        div(class = "panel-label", "Drilled year range"),
        actionButton(ns("play"), NULL, icon = icon("play"),
                     class = "btn-icon", title = "Play the selected years")
      ),
      uiOutput(ns("hist")),
      sliderInput(
        ns("years"), NULL,
        min = years[1], max = years[2], value = years,
        step = 1, sep = "", ticks = FALSE, width = "100%"
      ),
      uiOutput(ns("range_labels"))
    ),
    div(
      class = "filter-section",
      div(class = "panel-label", "Operator / licensee"),
      selectizeInput(
        ns("operators"), NULL, choices = NULL, multiple = TRUE, width = "100%",
        options = list(
          placeholder    = "All operators (e.g. Long Run)",
          dropdownParent = "body",
          render         = I(
            "{ item: function(item, escape) { return '<div>' + escape(item.value) + '</div>'; } }"
          )
        )
      )
    ),
    div(
      class = "filter-section",
      div(class = "panel-label", "Map layers"),
      input_switch(
        ns("homes"),
        tags$span(
          class = "layer-label",
          tags$span(class = "swatch", style = paste0("background:", permit_colour)),
          "New Homes (2018-2023)"
        ),
        value = FALSE
      ),
      input_switch(ns("unknown"), "Wells With Unknown Drill Year", value = TRUE)
    ),
    div(
      class = "filter-section",
      div(class = "panel-label", "Data source"),
      p(class = "caption",
        "Alberta Energy Regulator ST37, Orphan Well Association & City of Edmonton ",
        "(Dec 2026). Not affiliated with the City of Edmonton or the AER."),
      div(
        class = "filter-actions",
        actionButton(ns("clear"), "Clear filters", icon = icon("xmark")),
        downloadButton(ns("download"), "Download GeoJSON")
      )
    )
  )
}

mod_filters_server <- function(id, wells, preset = reactiveVal(NULL)) {
  moduleServer(id, function(input, output, session) {
    all_statuses <- rev(status_draw_order)
    year_limits  <- range(wells$spud_year, na.rm = TRUE)
    
    op_counts  <- sort(table(wells$licensee), decreasing = TRUE)
    op_choices <- setNames(
      names(op_counts),
      paste0(names(op_counts), " (",
             format(as.integer(op_counts), big.mark = ",", trim = TRUE), ")")
    )
    updateSelectizeInput(session, "operators", choices = op_choices, server = TRUE)
    
    state <- reactive(list(
      status    = input$status %||% character(0),
      years     = input$years,
      operators = input$operators %||% character(0),
      unknown   = input$unknown %||% TRUE,
      homes     = input$homes %||% FALSE
    ))
    
    counts <- reactive(
      status_counts(wells, state()$years, state()$operators, state()$unknown)
    )
    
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
    
    output$range_labels <- renderUI({
      req(input$years)
      div(class = "range-labels", span(input$years[1]), span(input$years[2]))
    })
    
    play <- reactiveValues(on = FALSE, paused = FALSE, start = NULL, end = NULL, year = NULL)
    
    set_play_button <- function(on) {
      updateActionButton(session, "play", icon = icon(if (on) "pause" else "play"))
    }
    
    stop_playing <- function(paused = FALSE) {
      play$on     <- FALSE
      play$paused <- paused
      set_play_button(FALSE)
    }
    
    apply_filters <- function(status, years, operators, unknown = TRUE, homes = FALSE) {
      stop_playing()
      updateCheckboxGroupInput(session, "status", selected = status)
      updateSliderInput(session, "years", value = years)
      updateSelectizeInput(session, "operators", choices = op_choices,
                           selected = operators, server = TRUE)
      update_switch("unknown", value = unknown, session = session)
      update_switch("homes", value = homes, session = session)
    }
    
    observeEvent(input$play, {
      if (play$on) {
        stop_playing(paused = TRUE)
        return()
      }
      
      resuming <- isTRUE(play$paused) &&
        isTRUE(all(input$years == c(play$start, play$year)))
      
      if (!resuming) {
        window     <- play_window(input$years, year_limits)
        play$start <- window[1]
        play$end   <- window[2]
        play$year  <- window[1]
        updateSliderInput(session, "years", value = c(window[1], window[1]))
      }
      
      play$paused <- FALSE
      play$on     <- TRUE
      set_play_button(TRUE)
    })
    
    observe({
      req(play$on)
      invalidateLater(120)
      isolate({
        if (play$year >= play$end) {
          stop_playing()
        } else {
          play$year <- play$year + 1
          updateSliderInput(session, "years", value = c(play$start, play$year))
        }
      })
    })
    
    observeEvent(input$clear, {
      apply_filters(all_statuses, year_limits, character(0), unknown = TRUE, homes = FALSE)
    })
    
    observeEvent(preset(), {
      p <- preset()
      apply_filters(p$status, p$years, p$operators,
                    unknown = p$unknown %||% TRUE, homes = p$homes %||% FALSE)
    }, ignoreNULL = TRUE)
    
    output$download <- downloadHandler(
      filename = function() paste0("edmonton-wells-", Sys.Date(), ".geojson"),
      content  = function(file) {
        f   <- state()
        out <- filter_wells(wells, f$status, f$years, f$operators, f$unknown)
        sf::st_write(out[, c("licence", "licensee", "status", "spud_year")],
                     file, driver = "GeoJSON", quiet = TRUE)
      }
    )
    
    state
  })
}