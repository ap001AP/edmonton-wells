# ==============================================================
# File:    app/R/story.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Defines the guided story stops: camera position,
#          filter preset (including unknown drill years and the
#          new-homes layer), highlighted wells, title and caption.
#          Every count in a caption is read from the app's data
#          files; the only external fact is Leduc No. 1's
#          discovery date.
# Author:  Abhi Patel
# ==============================================================

story_stops <- function(anchors, metrics, licensees, near_status, year_limits) {
  a <- function(id) anchors[anchors$id == id, ]
  m <- function(name) metrics$value[metrics$metric == name]
  n <- function(x) format(x, big.mark = ",", trim = TRUE)
  all_statuses <- names(status_colours)
  
  first   <- a("first_well")
  leduc   <- a("leduc")
  cluster <- a("redwater")
  lr_old  <- a("long_run_1949")
  lr_new  <- a("long_run_2017")
  secord  <- a("secord")
  
  long_run       <- licensees[grepl("LONG RUN", toupper(licensees$owa_licensee)), ]
  near_total     <- sum(near_status$permits)
  near_reclaimed <- sum(near_status$permits[near_status$nearest_status == "Reclaimed"])
  
  list(
    list(
      title     = paste0(first$spud_year, ": The First Well"),
      caption   = paste0(
        "The oldest well in the data (ringed): a Geological Survey of Canada ",
        "exploratory well near Victoria (licence ", first$licence, "), drilled ",
        leduc$spud_year - first$spud_year, " years before Leduc No. 1."
      ),
      center    = c(first$lon, first$lat),
      zoom      = 10,
      status    = all_statuses,
      years     = c(year_limits[1], 1900),
      operators = character(0),
      unknown   = FALSE,
      homes     = FALSE,
      highlight = first$licence
    ),
    list(
      title     = "1947: Leduc No. 1",
      caption   = paste0(
        "Imperial Leduc No. 1 (ringed, licence ", leduc$licence, ") was spudded in ",
        leduc$spud_year, " and came in on February 13, 1947, starting Alberta's ",
        "modern oil industry. Shown: every well drilled up to 1950."
      ),
      center    = c(leduc$lon, leduc$lat),
      zoom      = 10.5,
      status    = all_statuses,
      years     = c(year_limits[1], 1950),
      operators = character(0),
      unknown   = FALSE,
      homes     = FALSE,
      highlight = leduc$licence
    ),
    list(
      title     = "Redwater's Orphans",
      caption   = paste0(
        "Orphan wells only. ", n(m("orphan_wells")), " wells within 100 km of ",
        "Edmonton have no owner left to clean them up; one of the densest clusters ",
        "sits around Redwater and Bruderheim."
      ),
      center    = c(cluster$lon, cluster$lat),
      zoom      = 9.5,
      status    = "Orphan",
      years     = year_limits,
      operators = character(0),
      unknown   = TRUE,
      homes     = FALSE,
      highlight = character(0)
    ),
    list(
      title     = paste0("Same Company, ", lr_new$spud_year - lr_old$spud_year, " Years Apart"),
      caption   = paste0(
        lr_old$licensee, " left ", n(long_run$orphan_wells), " orphan wells here (",
        long_run$pct_of_orphans, "% of the total). The two ringed wells were drilled ",
        "decades apart: licence ", lr_old$licence, " (", lr_old$spud_year, ") and licence ",
        lr_new$licence, " (", lr_new$spud_year, ")."
      ),
      center    = c(mean(c(lr_old$lon, lr_new$lon)), mean(c(lr_old$lat, lr_new$lat))),
      zoom      = 10.5,
      status    = all_statuses,
      years     = year_limits,
      operators = lr_old$licensee,
      unknown   = TRUE,
      homes     = FALSE,
      highlight = c(lr_old$licence, lr_new$licence)
    ),
    list(
      title     = "New Homes on Old Oil Land",
      caption   = paste0(
        "Light dots are new-home permits. ", n(near_reclaimed), " of ", n(near_total),
        " permits (2018-2023) within 100 m of a well were nearest to a reclaimed well. ",
        "Around Secord, more new homes near wells were permitted than anywhere else ",
        "in the city."
      ),
      center    = c(secord$lon, secord$lat),
      zoom      = 13,
      status    = c("Reclaimed", "Abandoned"),
      years     = year_limits,
      operators = character(0),
      unknown   = TRUE,
      homes     = TRUE,
      highlight = character(0)
    )
  )
}