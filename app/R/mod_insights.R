# ==============================================================
# File:    app/R/mod_insights.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Floating, collapsible panel over the map: wells drilled
#          per decade stacked by today's status, and the status
#          breakdown of the current selection. Both follow every
#          filter, including the unknown-drill-year switch.
# Author:  Abhi Patel
# ==============================================================

mod_insights_ui <- function(id) {
  ns <- NS(id)
  div(
    class = "insights-panel",
    tags$button(
      type = "button", class = "insights-toggle", title = "Show or hide charts",
      onclick = "this.closest('.insights-panel').classList.toggle('collapsed')",
      icon("chevron-down")
    ),
    span(class = "insights-collapsed-label", "Charts"),
    div(
      class = "insight insight-wide",
      div(class = "insight-title", "Drilled per decade, by status today"),
      uiOutput(ns("decades"))
    ),
    div(class = "insight-divider"),
    div(
      class = "insight",
      div(class = "insight-title", "Status breakdown"),
      uiOutput(ns("breakdown"))
    )
  )
}

mod_insights_server <- function(id, wells, filters) {
  moduleServer(id, function(input, output, session) {
    year_limits <- range(wells$spud_year, na.rm = TRUE)
    
    visible <- reactive({
      f <- filters()
      filter_wells(wells, f$status, f$years, f$operators, f$unknown)
    })
    
    output$decades <- renderUI({
      d      <- decade_status_counts(visible(), year_limits)
      totals <- tapply(d$n, d$decade, sum)
      if (sum(totals) == 0) {
        return(div(class = "insight-empty", "No wells with a known drill year match these filters."))
      }
      peak <- max(totals)
      
      div(
        class = "decade-chart",
        lapply(names(totals), \(dec) {
          rows <- d[d$decade == as.integer(dec) & d$n > 0, ]
          rows <- rows[order(match(rows$status, status_draw_order)), ]
          div(
            class = "decade",
            div(
              class = "decade-area",
              div(
                class = "decade-bar",
                style = sprintf("height:%.1f%%", 100 * totals[[dec]] / peak),
                title = paste0(dec, "s: ", format(totals[[dec]], big.mark = ","), " wells"),
                lapply(seq_len(nrow(rows)), \(i) span(
                  class = "seg",
                  style = sprintf("flex-grow:%d; background:%s",
                                  rows$n[i], status_colours[[rows$status[i]]]),
                  title = paste0(rows$status[i], ": ", format(rows$n[i], big.mark = ","))
                ))
              )
            ),
            div(class = "decade-label",
                if (as.integer(dec) %% 50 == 0) dec else "")
          )
        })
      )
    })
    
    output$breakdown <- renderUI({
      b     <- status_breakdown(visible())
      shown <- b[b$n > 0, ]
      if (nrow(shown) == 0) {
        return(div(class = "insight-empty", "No wells match these filters."))
      }
      
      tagList(
        div(
          class = "breakdown-bar",
          lapply(seq_len(nrow(shown)), \(i) span(
            class = "seg",
            style = sprintf("flex-grow:%d; background:%s",
                            shown$n[i], status_colours[[shown$status[i]]]),
            title = sprintf("%s: %s (%.1f%%)", shown$status[i],
                            format(shown$n[i], big.mark = ","), shown$pct[i])
          ))
        ),
        div(
          class = "breakdown-legend",
          lapply(seq_len(nrow(shown)), \(i) span(
            class = "legend-item",
            span(class = "swatch",
                 style = paste0("background:", status_colours[[shown$status[i]]])),
            shown$status[i],
            span(class = "legend-pct", sprintf("%.1f%%", shown$pct[i]))
          ))
        )
      )
    })
  })
}