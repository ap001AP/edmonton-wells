-- ==============================================================
-- File:    sql/homes_by_distance.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: New-home permits and units in the analysis window by
--          distance band to the nearest well, including empty
--          bands, with cumulative units from nearest outward.
-- ==============================================================

SELECT
  b.dist_band,
  COUNT(p.row_id)                 AS permits,
  COALESCE(SUM(p.units_added), 0) AS units,
  SUM(COALESCE(SUM(p.units_added), 0)) OVER (ORDER BY b.band_order) AS cumulative_units
FROM distance_bands AS b
LEFT JOIN permits AS p
  ON  p.dist_band = b.dist_band
  AND p.period    = 'Analysis window'
GROUP BY b.dist_band, b.band_order
ORDER BY b.band_order;