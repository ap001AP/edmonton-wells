# ==============================================================
# File:    app/R/mod_story.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Story mode: numbered stop buttons and a Full view
#          reset over the map, plus a caption card with Next.
#          Each stop sets a filter preset (including map layers)
#          and a camera target with highlighted wells, which the
#          filter and map modules apply.
# Author:  Abhi Patel
# ==============================================================

mod_story_ui <- function(id, stops) {
  ns <- NS(id)
  div(
    class = "story-overlay",
    div(
      class = "story-bar",
      span(class = "story-label", "Story"),
      lapply(seq_along(stops), \(i) actionButton(
        ns(paste0("stop_", i)), i,
        class = "story-step", title = stops[[i]]$title
      )),
      actionButton(ns("reset"), "Full view", class = "story-reset")
    ),
    uiOutput(ns("card"))
  )
}

mod_story_server <- function(id, stops, preset, camera, year_limits, home_view) {
  moduleServer(id, function(input, output, session) {
    current <- reactiveVal(0)
    
    go_to <- function(i) {
      s <- stops[[i]]
      current(i)
      preset(list(status = s$status, years = s$years, operators = s$operators,
                  unknown = s$unknown, homes = s$homes, at = Sys.time()))
      camera(list(center = s$center, zoom = s$zoom,
                  highlight = s$highlight, at = Sys.time()))
      session$sendCustomMessage("story-active", session$ns(paste0("stop_", i)))
    }
    
    lapply(seq_along(stops), \(i) {
      observeEvent(input[[paste0("stop_", i)]], go_to(i))
    })
    
    observeEvent(input$next_stop, {
      if (current() < length(stops)) go_to(current() + 1)
    })
    
    observeEvent(input$reset, {
      current(0)
      preset(list(status = names(status_colours), years = year_limits,
                  operators = character(0), unknown = TRUE, homes = FALSE,
                  at = Sys.time()))
      camera(c(home_view, list(highlight = character(0), at = Sys.time())))
      session$sendCustomMessage("story-active", "")
    })
    
    output$card <- renderUI({
      i <- current()
      if (i == 0) return(NULL)
      s <- stops[[i]]
      div(
        class = "story-card",
        div(class = "story-count", paste0("Stop ", i, " of ", length(stops))),
        div(class = "story-title", s$title),
        p(class = "story-caption", s$caption),
        if (i < length(stops)) {
          actionButton(session$ns("next_stop"), "Next", icon = icon("arrow-right"),
                       class = "story-next")
        }
      )
    })
  })
}