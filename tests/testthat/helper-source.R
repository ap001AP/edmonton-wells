# ==============================================================
# File:    tests/testthat/helper-source.R
# Project: Wells Under the City (edmonton-wells)
# Purpose: Loads every function file in R/ so tests run against
#          the same code the pipeline and app use.
# Author:  Abhi Patel
# ==============================================================

r_files <- list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE)
invisible(lapply(r_files, source))

r_files <- c(
  list.files(here::here("R"), pattern = "\\.R$", full.names = TRUE),
  list.files(here::here("app", "R"), pattern = "\\.R$", full.names = TRUE)
)
invisible(lapply(r_files, source))