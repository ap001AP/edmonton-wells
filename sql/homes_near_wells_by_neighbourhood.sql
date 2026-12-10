-- ==============================================================
-- File:    sql/homes_near_wells_by_neighbourhood.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Neighbourhoods with the most new homes within a given
--          distance (metres, parameter 1) of a well.
-- ==============================================================

SELECT
  neighbourhood,
  COUNT(*)                     AS permits,
  SUM(units_added)             AS units,
  ROUND(MIN(nearest_dist_m), 0) AS closest_m
FROM permits
WHERE period = 'Analysis window'
  AND nearest_dist_m <= ?
GROUP BY neighbourhood
ORDER BY units DESC, neighbourhood
LIMIT 15;