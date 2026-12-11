# ==============================================================
# File:    scripts/06_analysis.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Runs the named SQL queries for the headline metrics
#          and summary tables, and writes them to app/data for
#          the dashboard and the findings memo.
# Author:  Abhi Patel
# ==============================================================

invisible(lapply(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  source
))

con <- connect_db()

metrics <- headline_metrics(con)

tables <- list(
  well_status_counts                = run_sql(con, "well_status_counts"),
  orphan_stages                     = run_sql(con, "orphan_stages"),
  orphans_by_original_licensee      = run_sql(con, "orphans_by_original_licensee"),
  orphans_by_decade                 = run_sql(con, "orphans_by_decade"),
  orphans_recent_share              = run_sql(con, "orphans_recent_share", list(2000)),
  wells_in_city                     = run_sql(con, "wells_in_city"),
  homes_by_distance                 = run_sql(con, "homes_by_distance"),
  homes_near_wells_by_neighbourhood = run_sql(con, "homes_near_wells_by_neighbourhood", list(100)),
  homes_near_wells_by_status        = run_sql(con, "homes_near_wells_by_status", list(100))
)

dbDisconnect(con, shutdown = TRUE)

dir.create(paths$app_data, showWarnings = FALSE, recursive = TRUE)
write.csv(metrics, file.path(paths$app_data, "headline_metrics.csv"), row.names = FALSE)
for (name in names(tables)) {
  write.csv(tables[[name]], file.path(paths$app_data, paste0(name, ".csv")), row.names = FALSE)
}

print(metrics, n = Inf, width = Inf)
for (name in names(tables)) {
  message("\n── ", name, " ──")
  print(tables[[name]], n = Inf)
}