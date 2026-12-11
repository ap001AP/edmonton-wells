# Data sources

Raw files live in `data/raw/` and are not committed to git (size and licensing).
Processed outputs in `data/processed/` are rebuilt by `scripts/run_all.R`.
Validation reports for every processed dataset are in `reports/`.

## AER ST37: List of Wells in Alberta

- **Publisher:** Alberta Energy Regulator (AER)
- **Product:** ST37 List of All Wells in Alberta, geodatabase package (free, self-serve)
- **Where:** AER Products and Services Catalogue, ST37
- **Downloaded:** 2026-12-09 (manual)
- **Saved as:** `data/raw/st37/st37_wells.gdb/`
- **CRS:** NAD83 / Alberta 10-TM (Forest), EPSG:3400
- **Layers used:** Surface Hole (one row per licence), Production String (status per string)

## OWA Orphan Inventory

- **Publisher:** Orphan Well Association (OWA)
- **Product:** Site-specific orphan inventory list (XLSX, sheet "Full Inventory")
- **Where:** orphanwell.ca, Inventory
- **Downloaded:** 2026-12-09 (manual)
- **Saved as:** `data/raw/owa/owa_inventory.xlsx`
- **Note:** OWA updates the inventory monthly; counts depend on download date.

## City of Edmonton: General Building Permits

- **Publisher:** City of Edmonton, Open Government Licence – Edmonton
- **Dataset:** General Building Permits (`24uj-dj8v`), data.edmonton.ca
- **Downloaded:** 2026-12-10 via `scripts/01_download.R` (SODA API, paged)
- **Filter at download:** `work_type = '(01) Building - New' AND units_added > 0`
  (new construction that adds housing units)
- **Saved as:** `data/raw/coe/permits_new_homes.csv`
- **Completeness check:** row count must equal the API's own count (47,580 on download date);
  no duplicate `row_id`.

## City of Edmonton: Corporate Boundary

- **Publisher:** City of Edmonton, Open Government Licence – Edmonton
- **Dataset:** City of Edmonton Corporate Boundary (`qqvh-dp5m`), data.edmonton.ca
- **Downloaded:** 2026-12-10 via `scripts/01_download.R`
- **Saved as:** `data/raw/coe/city_boundary.geojson`

## Processing pipeline

| Script | Output |
|---|---|
| `01_download.R` | City of Edmonton raw files |
| `02_clean_wells.R` | `wells_st37.gpkg`: drilled oil and gas wells within 100 km of Edmonton |
| `03_clean_orphans.R` | `wells_capital_region.gpkg`: final well layer with OWA orphan status |
| `04_city_layers.R` | `permits_new_homes.gpkg`, `city_boundary.gpkg` |
| `05_build_db.R` | DuckDB database with wells, permits and the city boundary |
| `06_analysis.R` | `headline_metrics.csv` and summary tables in `app/data/` |
| `07_app_data.R` | `wells.rds`, `permits.rds`, `city_boundary.rds`, `story_anchors.csv` in `app/data/` |

**Well funnel:** 541,952 licences → 482,615 drilled → 482,017 oil and gas → 30,651 within 100 km.

## Known data issues and decisions

### Wells (ST37)

- **Padded text:** Production-string licence numbers have a leading space and status fields
  have trailing spaces. All text is trimmed before joining.
- **UTC date shift:** Production-string dates are midnight UTC; converting in local time shifts
  them back one day. Dates are converted with `tz = "UTC"`. The AER OneStop Map Viewer itself
  displays status dates shifted to the previous evening.
- **Undrilled licences:** Licences with no spud date (all Cancelled, plus some Issued/Amended)
  are excluded as never drilled. ~118 decommissioned wells with missing spud dates are kept.
- **Historic dates:** Some early wells have year-only dates stored as Jan 1 (e.g. the 1897 GSC
  Victoria well, licence X0000428). Valid spud range starts at 1880.
- **Non-oil-and-gas wells excluded:** Domestic Water Well, Alberta Environment-Water Management,
  Camfield Groundwater Services (groundwater). Water-named oil companies (Headwater, Tidewater,
  Redwater) are kept.
- **Status precedence:** Closed licences (Abandoned, RecCertified, RecExempt, Suspension) take
  their status from the licence. Open licences take the most active production string
  (Active > Inactive > Abandoned).
- **"Active" means reported operating mode,** not confirmed recent production.
- **Unclassified wells ("Other", 116 wells, 0.4%):** Licences with no production strings
  reported (mostly recent wells awaiting first filings), or strings with a fluid code but no
  mode or type, concentrated in Ember Resources (coalbed methane, fluid code 22) and Fort
  Saskatchewan industrial operators (Dow, Keyera).
- **Reporting lag:** ST37 can lag the AER map viewer for brand-new wells (e.g. licence 0522414
  shows as an in-service oil well in the viewer but has no reported mode in the ST37 snapshot).

### Orphans (OWA)

- **Title block:** The export has a title above the header; the header row is found by content
  ("Site Name"), not a fixed row offset.
- **"(blank)" text** is converted to missing values.
- **Wells only:** components starting with "Well" are kept; built-not-drilled wellsites,
  pipelines and facilities are excluded. 3 "UNLICENSED" wells cannot be joined and are dropped.
- **Join key:** licence number only (licensee names differ in case and form between sources).
  Match rate to ST37: 99.99%.
- **Current orphan:** in the OWA inventory with a department other than Closed. Closed and
  transferred wells keep their ST37 status but are flagged `owa_history`.
- **OWA care is not orphan status:** AlphaBow Energy sites have been under OWA care since 2023
  but are not in the orphan inventory (confirmed Dec 2026), so they keep their ST37 status.

### Building permits (City of Edmonton)

- **Permit number withheld:** `permit_number` is listed in the dataset metadata but empty for
  every new-home permit; the API omits it entirely. `row_id` is the permit identifier.
  Columns are enforced with `complete_schema()` so blank or missing fields can't break cleaning.
- **Column name typo:** the City's field is `neighbourhood_numberr`; it is renamed to
  `neighbourhood_number` in one place during cleaning.
- **Dates:** issue dates arrive as text timestamps without a time zone; the date part is taken
  directly to avoid any time zone shift.
- **Geocoding coverage:** New-home permits are geocoded less often than permits overall
  (76–87% in 2009–2017, 95–99% in 2018–2023, 84% in 2024, 25–34% in 2025–26). Recent new
  subdivisions are the least geocoded, which would bias recent proximity counts downward.
- **Reporting periods:**
  - *Analysis window* (2018–2023): all headline numbers.
  - *Earlier records* (2009–2017): mapped, ~85% geocoded, not compared with later years.
  - *Partial geocoding* (2024): mapped, noted as 84% geocoded.
  - *Incomplete* (2025–2026): mapped only, excluded from all counts.
- **Series break:** New-home permits jump from 884 (2017) to 2,821 (2018), most likely a change
  in how permits are recorded rather than a real construction boom. No trends are drawn across
  2017/2018.

### Proximity analysis

- **Parcel points, not footprints:** permit coordinates mark the address or parcel, not the
  building. Distances describe proximity only and say nothing about compliance with the AER
  Directive 079 5 m setback for abandoned wells.
- **Distance bands:** 0–25, 25–50, 50–100, 100–250, 250 m+ (upper edge inclusive).
- **Nearest well:** measured to the nearest well of any status in EPSG:3400 (metres); the
  nearest well's status is recorded so results can be broken down by status.
- **Dashboard homes layer:** shows the 23,980 geocoded new-home permits from the 2018–2023
  analysis window only. Popups show issue date, units, nearest-well distance and status, and
  neighbourhood, but no street address: placing specific homes next to wells on a public map
  doesn't require identifying them.

## Backlog

- Add a depth range filter from `Final_Total_Depth`.
- Decode `Status_Fluid` codes using the AER code conversion file (oil vs gas colours; revisit
  "Other" wells).
- Fill missing 2025–26 permit coordinates by matching addresses to City of Edmonton address
  points.
- Add neighbourhood boundaries for neighbourhood-level summaries.