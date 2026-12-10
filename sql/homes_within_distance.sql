-- ==============================================================
-- File:    sql/homes_within_distance.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: New-home permits and units in the analysis window
--          within a given distance (metres, parameter 1) of a well.
-- ==============================================================

SELECT
  COUNT(*)                     AS permits,
  COALESCE(SUM(units_added), 0) AS units
FROM permits
WHERE period = 'Analysis window'
  AND nearest_dist_m <= ?;