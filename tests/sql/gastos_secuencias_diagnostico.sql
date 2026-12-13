-- Solo lectura. Ejecutar en la base donde falla la creacion del gasto.
-- Comparar la restriccion del error 23505 de TomEE con esta lista.
select conrelid::regclass as tabla, conname as restriccion,
       pg_get_constraintdef(oid) as definicion
from pg_constraint
where conrelid in ('public.con_gasto_encabezado'::regclass, 'public.con_gasto_detalle'::regclass)
  and contype in ('p', 'u');

-- No consume nextval ni cambia secuencias. El DEFAULT puede referir a una
-- secuencia sin OWNED BY, por eso se muestran tambien sus dependencias.
select c.oid::regclass as tabla, a.attname as columna,
       pg_get_expr(d.adbin, d.adrelid) as valor_default,
       s.oid::regclass as secuencia, ps.last_value, ps.increment_by, ps.cache_size,
       case when c.oid = 'public.con_gasto_encabezado'::regclass
            then (select max(id) from public.con_gasto_encabezado)
            else (select max(id) from public.con_gasto_detalle) end as maximo_id
from pg_class c
join pg_attribute a on a.attrelid = c.oid and a.attname = 'id'
left join pg_attrdef d on d.adrelid = c.oid and d.adnum = a.attnum
left join pg_depend dep on dep.classid = 'pg_attrdef'::regclass and dep.objid = d.oid
                      and dep.refclassid = 'pg_class'::regclass
left join pg_class s on s.oid = dep.refobjid and s.relkind = 'S'
left join pg_namespace ns on ns.oid = s.relnamespace
left join pg_sequences ps on ps.schemaname = ns.nspname and ps.sequencename = s.relname
where c.oid in ('public.con_gasto_encabezado'::regclass, 'public.con_gasto_detalle'::regclass)
  and (s.oid is not null or dep.objid is null);

-- last_value puede ser NULL por permisos; cache_size > 1 incluye reservas.
-- Una secuencia atrasada es una posible causa, no una prueba de que cualquier
-- error de unicidad se resuelva cambiandola. Revisar tambien triggers.
select tgrelid::regclass as tabla, tgname, pg_get_triggerdef(oid) as definicion
from pg_trigger
where tgrelid in ('public.con_gasto_encabezado'::regclass, 'public.con_gasto_detalle'::regclass)
  and not tgisinternal;

-- El importador/desktop usa consecutivos(53); la captura manual usa el DEFAULT
-- de con_gasto_detalle.id. Revisar AMBOS generadores antes de ajustar valores.
select c.id as configuracion, c.consecutivo as proxima_partida_desktop,
       (select max(id) from public.con_gasto_detalle) as maximo_id,
       exists(select 1 from public.con_gasto_detalle d where d.id = c.consecutivo) as colision_actual
from public.consecutivos c where c.id = 53;
