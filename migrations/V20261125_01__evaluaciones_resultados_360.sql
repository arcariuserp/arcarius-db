-- Consulta de resultados 360 para GET /api/evaluaciones/resultados.
-- Ejecutar en la base de cada cliente que utilice el dashboard.
-- No modifica registros existentes ni expone identificadores de evaluadores.
BEGIN;
CREATE SCHEMA IF NOT EXISTS evaluaciones;

CREATE OR REPLACE FUNCTION evaluaciones.resultados_360()
RETURNS jsonb
LANGUAGE sql
STABLE
AS $function$
    SELECT COALESCE(jsonb_agg(datos ORDER BY datos.fecha DESC, datos.id DESC), '[]'::jsonb)
    FROM (
        SELECT r.id, r.id_eva_cuestionario, c.descripcion AS titulo_cuestionario,
               r.fecha,
               CASE
                   WHEN jsonb_typeof(r.respuesta) = 'array' THEN r.respuesta
                   -- El registro interno historico guarda el body {respuesta: [...]}.
                   WHEN jsonb_typeof(r.respuesta -> 'respuesta') = 'array'
                       THEN r.respuesta -> 'respuesta'
                   ELSE '[]'::jsonb
               END AS respuesta
        FROM public.eva_cuestionario_resultados r
        JOIN public.eva_cuestionario c ON c.id = r.id_eva_cuestionario
    ) datos;
$function$;
COMMENT ON FUNCTION evaluaciones.resultados_360() IS
    'Resultados de evaluaciones para analisis agregado 360, sin identidad del evaluador.';
COMMIT;

-- Validacion sugerida: SELECT evaluaciones.resultados_360();
-- Verificar arreglo vacio sin registros y respuestas JSON como arreglo en ambos formatos.
-- No requiere indices nuevos: la consulta inicial recupera el conjunto completo por cliente.
