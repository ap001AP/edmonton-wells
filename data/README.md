# Data sources

Raw files live in `data/raw/` and are not committed to git (size and licensing).
Processed outputs in `data/processed/` are rebuilt by `scripts/run_all.R`.

## AER ST37: List of Wells in Alberta

- **Publisher:** Alberta Energy Regulator (AER)
- **Product:** ST37 List of All Wells in Alberta, geodatabase package (free, self-serve)
- **Where:** AER Products and Services Catalogue, ST37
- **Downloaded:** 2026-12-09
- **Saved as:** `data/raw/st37/st37_wells.gdb/`
- **CRS:** NAD83 / Alberta 10-TM (Forest), EPSG:3400
- **Layers used:** Surface Hole (one row per licence), Production String (status per string)

## OWA Orphan Inventory

- **Publisher:** Orphan Well Association (OWA)
- **Product:** Site-specific orphan inventory list (XLSX)
- **Where:** orphanwell.ca, Inventory
- **Downloaded:** 2026-12-09
- **Saved as:** `data/raw/owa/owa_inventory.xlsx`
- **Note:** OWA updates the inventory monthly; counts depend on download date.

## Known data issues and decisions

- **Padded text:** ST37 production-string licence numbers have a leading space and
  status fields have trailing spaces. All text is trimmed before joining.
- **UTC date shift:** Production-string dates are midnight UTC; converting in local
  time shifts them back one day. Dates are converted with `tz = "UTC"`. The AER
  OneStop Map Viewer itself displays status dates shifted to the previous evening.
- **Undrilled licences:** Licences with no spud date (all Cancelled, plus some
  Issued/Amended) are excluded as never drilled. ~118 decommissioned wells with
  missing spud dates are kept.
- **Historic dates:** Some early wells have year-only dates stored as Jan 1
  (e.g. the 1897 GSC Victoria well, licence X0000428).
- **Non-oil-and-gas wells excluded:** Domestic Water Well, Alberta
  Environment-Water Management, Camfield Groundwater Services (groundwater).
  Water-named oil companies (Headwater, Tidewater, Redwater) are kept.
- **Unclassified wells ("Other", 120 wells, 0.4%):** 23 licences have no
  production strings reported (mostly recent wells awaiting first filings).
  97 have strings with a fluid code but no mode or type, concentrated in
  Ember Resources (coalbed methane, fluid code 22) and Fort Saskatchewan
  industrial operators (Dow, Keyera).
- **Reporting lag:** ST37 can lag the AER map viewer for brand-new wells
  (e.g. licence 0522414 shows as an in-service oil well in the viewer but has no
  reported mode in the ST37 snapshot).