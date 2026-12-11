-- ==============================================================
-- File:    sql/homes_near_wells_by_status.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: New-home permits and units in the analysis window
--          within a given distance (metres, parameter 1) of a
--          well, by the status of that nearest well.
-- ==============================================================

SELECT
  nearest_status,
  COUNT(*)         AS permits,
  SUM(units_added) AS units
FROM permits
WHERE period = 'Analysis window'
  AND nearest_dist_m <= ?
GROUP BY nearest_status
ORDER BY permits DESC, nearest_status;