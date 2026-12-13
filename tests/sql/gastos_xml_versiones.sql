-- SOLO LECTURA. Si la conexion reporta 25P02, ejecutar primero ROLLBACK;
-- en esa misma conexion, antes de ejecutar este diagnostico.
-- Ejecutar en la misma base donde se correra la prueba de integracion.
with lector as (
    select pg_get_functiondef(to_regprocedure('public.stp_con_gasto_partida(bigint)')) as definicion
)
select current_database() as base_actual, current_schema() as esquema_actual,
       definicion is not null as existe_lector,
       coalesce(position('http://www.sat.gob.mx/cfd/4' in definicion) > 0
           and position('v_namespaces' in definicion) > 0
           and position('split_part' in definicion) = 0, false) as lector_v04_instalado,
       coalesce(position('split_part' in definicion) > 0, false) as conserva_lector_anterior
from lector;

-- Identificar tambien sobrecargas/otras versiones en esquemas distintos.
select n.nspname as esquema, p.proname as funcion,
       pg_get_function_identity_arguments(p.oid) as argumentos
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where p.proname in ('stp_con_gasto_partida', '_tr_con_gasto_detalle_archivo_inserta')
order by esquema, funcion, argumentos;
