-- Solo lectura: compartir los resultados para revisar el calculo contable.
select n.nspname as esquema, p.proname as funcion,
       pg_get_function_identity_arguments(p.oid) as argumentos,
       pg_get_functiondef(p.oid) as definicion
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where p.proname = 'sp_con_gasto_detalle_insert';

select t.tgrelid::regclass as tabla, t.tgname as trigger,
       pg_get_triggerdef(t.oid) as definicion_trigger,
       pg_get_functiondef(t.tgfoid) as definicion_funcion
from pg_trigger t
where t.tgrelid in ('public.con_gasto_detalle'::regclass, 'public.con_gasto_detalle_impuesto'::regclass)
  and not t.tgisinternal
order by tabla, trigger;
