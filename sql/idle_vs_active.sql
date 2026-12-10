-- ==============================================================
-- File:    sql/idle_vs_active.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Idle or orphaned wells compared with active wells.
-- ==============================================================

WITH counts AS (
  SELECT
    COUNT(*) FILTER (WHERE status IN ('Inactive', 'Orphan')) AS idle_or_orphan,
    COUNT(*) FILTER (WHERE status = 'Active')                AS active
  FROM wells
)
SELECT
  idle_or_orphan,
  active,
  ROUND(CAST(idle_or_orphan AS DOUBLE) / NULLIF(active, 0), 2) AS ratio
FROM counts;