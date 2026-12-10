-- ==============================================================
-- File:    sql/orphan_stages.sql
-- Project: Wells Under the City (edmonton-wells)
-- Purpose: Wells ever in the OWA inventory, by life-cycle stage.
-- ==============================================================

SELECT
  owa_stage,
  COUNT(*) AS wells
FROM wells
WHERE owa_history
GROUP BY owa_stage
ORDER BY wells DESC, owa_stage;