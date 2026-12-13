-- Validacion posterior a V20260807_03__extintores_catalogo_ubicaciones.sql
select case
           when exists (
               select 1
                 from information_schema.columns
                where table_schema = 'public'
                  and table_name = 'con_activo_extintor_ubicacion'
                  and column_name = 'version'
           ) then 'OK'
           else 'FALTA COLUMNA VERSION'
       end as estructura;

select n.nspname as esquema,
       p.proname as funcion,
       pg_get_function_identity_arguments(p.oid) as argumentos
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'activo'
   and p.proname in (
       'con_activo_extintor_ubicaciones',
       'con_activo_extintor_ubicacion_guardar',
       'con_activo_extintor_ubicacion_estatus'
   )
 order by p.proname;

select activo.con_activo_extintor_ubicaciones('', true) as catalogo_ubicaciones;
