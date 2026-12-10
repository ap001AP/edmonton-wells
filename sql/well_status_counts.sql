-- ==============================================================
-- File:    sql/well_status_counts.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Wells by status with share of total.
-- ==============================================================

SELECT
  status,
  COUNT(*) AS wells,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM wells
GROUP BY status
ORDER BY wells DESC;