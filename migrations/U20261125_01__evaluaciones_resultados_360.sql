-- Revertir despues de retirar el consumidor GET /api/evaluaciones/resultados.
BEGIN;
DROP FUNCTION IF EXISTS evaluaciones.resultados_360();
COMMIT;
