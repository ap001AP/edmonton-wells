# Wells Under the City

**An interactive map and spatial analysis of 30,651 oil and gas wells within 100 km of Edmonton, and the new homes being built near them.**

**[Open the live dashboard →](https://sportspire.shinyapps.io/edmonton-wells/)**

![Edmonton Wells Monitor dashboard](docs/img/full-view.png)

Alberta has drilled more than half a million oil and gas wells since the 1890s. Many of them are now empty, sealed or abandoned, and some have no owner left to clean them up. This project maps every well around Edmonton, follows what happened to them, and checks how close the city's newest homes are to old well sites.

Built in R with sf, DuckDB, Shiny and MapLibre. The data pipeline is tested and validated end to end: every number in the app and the findings memo comes from tested SQL, not typed in by hand.

---

## Key findings

| # | Finding | Source |
|---|---|---|
| 1 | **2,503 orphan wells** lie within 100 km of Edmonton. | [`sql/well_status_counts.sql`](sql/well_status_counts.sql) |
| 2 | **One company, Long Run Exploration, left 1,009 of them (40.3%).** Long Run and Sequoia Resources together account for **65%** of the region's orphan wells. | [`sql/orphans_by_original_licensee.sql`](sql/orphans_by_original_licensee.sql) |
| 3 | **Orphans are mostly recent wells, not old ones.** 55.7% of orphan wells were drilled in 2000 or later, compared with 28.8% of all wells in the region, so orphans are **1.9×** more likely to be recent. | [`sql/orphans_recent_share.sql`](sql/orphans_recent_share.sql) |
| 4 | **990 new-home permits (1,271 units) issued from 2018 to 2023 are within 100 m of a well.** 984 of them are nearest to a reclaimed well and 6 to an abandoned well. Secord, Rosenthal and Chappelle have the most. | [`sql/homes_within_distance.sql`](sql/homes_within_distance.sql), [`sql/homes_near_wells_by_status.sql`](sql/homes_near_wells_by_status.sql) |
| 5 | **548 wells sit inside Edmonton's city limits.** | [`sql/wells_in_city.sql`](sql/wells_in_city.sql) |

The full write-up, with method and caveats, is in the **[findings memo](https://ap001ap.github.io/edmonton-wells/analysis/findings.html)**.

---

## Key terms

If you're new to oil and gas, these are the words the dashboard uses.

- **Well:** a hole drilled into the ground to find or produce oil or gas. Each one is identified by a **licence** number from the Alberta Energy Regulator (AER).
- **Licensee:** the company legally responsible for a well, from drilling all the way through clean-up.
- **Spud date:** the day drilling started. The dashboard uses it as the well's "drilled" year.
- **Active:** the well is in use: producing oil or gas, injecting fluid, or serving another purpose such as disposal, storage or monitoring.
- **Inactive:** the well has stopped operating (suspended, shut in, or drilled but never put into service) but hasn't been permanently sealed. It still belongs to a company, which must eventually clean it up.
- **Abandoned:** the well has been permanently plugged with cement and cut off below the surface. The land above it may not be restored yet.
- **Reclaimed:** the final stage. The well is sealed **and** the land has been restored and signed off by the regulator.
- **Orphan well:** a well whose owner has gone bankrupt or no longer exists, so no company is left to pay for plugging and clean-up. The responsibility passes to the **Orphan Well Association (OWA)**, an organisation funded by the oil and gas industry that cleans up these sites.
- **Other:** a small group (116 wells) whose records don't fit any of the categories above, for example an open licence with no usable operating record.

The difference between **abandoned** and **orphan** matters: an abandoned well has been sealed by its owner, while an orphan well has *no* owner, and may or may not have been sealed yet.

---

## Story mode

The dashboard includes a five-stop guided tour. Each stop moves the map, sets the filters, and rings the key wells. Every caption is built from the data, not hand-written.

| Stop | What it shows |
|---|---|
| 1. **1897: The First Well** | The oldest well in the data, a Geological Survey of Canada exploratory well near Victoria, drilled 49 years before Leduc No. 1. |
| 2. **1947: Leduc No. 1** | The discovery that started Alberta's modern oil industry, with every well drilled up to 1950. |
| 3. **Redwater's Orphans** | Orphan wells only, with one of the densest clusters around Redwater and Bruderheim. |
| 4. **Same Company, 68 Years Apart** | Long Run Exploration's orphan wells, ringing a 1949 well and a 2017 well left by the same company. |
| 5. **New Homes on Old Oil Land** | New-home permits from 2018 to 2023 around Secord, next to reclaimed wells. |

<p>
  <img src="docs/img/stop1-first-well.png" width="32%" alt="Stop 1: the first well">
  <img src="docs/img/stop4-long-run.png" width="32%" alt="Stop 4: Long Run Exploration">
  <img src="docs/img/stop5-new-homes.png" width="32%" alt="Stop 5: new homes near reclaimed wells">
</p>

Beyond the tour, you can filter by well status, drilled-year range (with a play button that animates drilling over time) and operator. You can also show the new-home layer, hide wells with no drill date, and download the current selection as GeoJSON.

---

## Data funnel

How the AER's full provincial well list was narrowed down to the wells on the map:

| Step | Wells | What was removed |
|---|---:|---|
| All AER ST37 well licences in Alberta | 541,952 | — |
| Drilled | 482,615 | Cancelled licences, and licences with no drilling date and no sign of ever being drilled |
| Oil and gas wells | 482,017 | Water wells: domestic water wells, Alberta Environment water-management wells, and wells held by a groundwater contractor |
| **Within 100 km of Edmonton** | **30,651** | Wells outside the study region |

Current status of the 30,651 wells:

| Status | Wells |
|---|---:|
| Reclaimed | 15,050 |
| Abandoned | 5,693 |
| Active | 3,908 |
| Inactive | 3,381 |
| Orphan | 2,503 |
| Other | 116 |

---

## How the numbers are checked

Testing was the priority throughout. A map is only as trustworthy as the cleaning behind it.

- **129 automated tests** (testthat) cover cleaning rules, spatial helpers, validation, the metrics, the app's filter logic and story mode. Each data-cleaning bug found during the project became a regression test.
- **Golden wells:** 6 wells were checked by hand against the AER's official OneStop viewer, and the pipeline must reproduce their details exactly.
- **SQL vs R reconciliation:** the headline numbers are computed in DuckDB SQL and cross-checked against an independent R calculation.
- **Validation reports** (pointblank) check every cleaned dataset against explicit rules:
  - [Wells validation report](https://ap001ap.github.io/edmonton-wells/reports/validation_wells.html)
  - [Orphan wells validation report](https://ap001ap.github.io/edmonton-wells/reports/validation_orphans.html)
  - [Building permits validation report](https://ap001ap.github.io/edmonton-wells/reports/validation_permits.html)
- **No hand-typed numbers:** the app, the findings memo and this README draw on the same tested outputs.

---

## Pipeline

```
scripts/01_download.R      Download the City of Edmonton permits and boundary (Socrata API)
scripts/02_clean_wells.R   Clean the AER ST37 geodatabase, keep drilled oil and gas wells within 100 km → wells_st37.gpkg
scripts/03_clean_orphans.R Join the OWA orphan inventory to set orphan status → wells_capital_region.gpkg
scripts/04_city_layers.R   Clean new-home permits and the city boundary
scripts/05_build_db.R      Load everything into DuckDB
scripts/06_analysis.R      Run the SQL, write headline metrics and tables
scripts/07_app_data.R      Build compact, display-ready data for the app
scripts/run_all.R          Run all of the above in order
```

### Project structure

```
R/              Cleaning, spatial, validation and metric functions (tested)
sql/            One query per finding
scripts/        The numbered pipeline
app/            Shiny dashboard (modules in app/R, styles and JS in app/www)
analysis/       Findings memo (Quarto)
reports/        Validation reports
tests/testthat/ Test suite
data/           Raw and processed data (see data/README.md)
```

---

## Run it yourself

Requires R 4.6+.

```r
renv::restore()
source("scripts/run_all.R")
testthat::test_dir("tests/testthat")
shiny::runApp("app")
```

Raw data sources and download steps are listed in [`data/README.md`](data/README.md).

**Tools:** sf, dplyr, DuckDB, httr2, pointblank, testthat, Shiny, bslib, mapgl (MapLibre), Quarto, renv.

---

## Caveats

- **Permit locations are points, not building footprints.** "Within 100 m" means the permit's mapped point is within 100 m of the well's surface location.
- **This is not a compliance check.** The AER's Directive 079 sets rules for building near abandoned wells. This project measures distances only and makes no claims about whether any development meets those rules.
- **Reclaimed doesn't mean dangerous.** Most homes near wells are near reclaimed sites, which are sealed and restored. The finding is about where the city is growing, not a safety assessment.
- **Well status comes from the AER's reported licence status and operating mode,** not from an on-site inspection. "Active" means the well's latest reported mode is an in-use one.
- **Some drill dates are placeholders.** Older records often use January 1 when only the year is known (for example, the 1897 well shows 1897-01-01).
- **Wells with no recorded drill date** are kept in the data. The dashboard shows them by default and lets you hide them.
- **The permit analysis covers 2018–2023.** Permits from 2025–2026 are incomplete in the source data and are excluded.

---

## Data sources

- **Alberta Energy Regulator:** ST37 List of Wells in Alberta (well locations, licences, statuses)
- **Orphan Well Association:** orphan well inventory
- **City of Edmonton Open Data:** building permits and the city boundary, under the Open Government Licence – City of Edmonton

Data as of December 2026. This project is independent and is not affiliated with the City of Edmonton, the Alberta Energy Regulator, or the Orphan Well Association.

---

**Author:** Abhi Patel · [Live dashboard](https://sportspire.shinyapps.io/edmonton-wells/)