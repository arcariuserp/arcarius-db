/*
  Evolucion del catalogo de equipos para Arcarius Web.
  Compatible con las tablas tal_equipo, tal_equipo_clasifica,
  tal_equipo_detalle y tal_equipo_detalle_valores existentes.
*/

create schema if not exists taller;

alter table tal_equipo add column if not exists serie varchar;
alter table tal_equipo add column if not exists codigo varchar;
alter table tal_equipo add column if not exists marca varchar;
alter table tal_equipo add column if not exists modelo varchar;
alter table tal_equipo add column if not exists numero varchar;
alter table tal_equipo add column if not exists alcance varchar;
alter table tal_equipo add column if not exists resolucion varchar;

create index if not exists idx_tal_equipo_clasifica
    on tal_equipo(id_tal_equipo_clasifica);
create index if not exists idx_tal_equipo_detalle_clasifica
    on tal_equipo_detalle(id_tal_equipo_clasifica, orden);
create index if not exists idx_tal_equipo_detalle_valores_equipo
    on tal_equipo_detalle_valores(id_tal_equipo, id_tal_equipo_detalle);

create or replace function taller.get_equipos_catalogo(p_referencia varchar default '')
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', equipo.id,
        'descripcion', equipo.descripcion,
        'clasificacion', clasifica.descripcion,
        'productos', coalesce(refacciones.total, 0),
        'productos_programables', coalesce(refacciones.programables, 0)
    ) order by equipo.descripcion), '[]'::jsonb)
    from tal_equipo equipo
    inner join tal_equipo_clasifica clasifica on clasifica.id = equipo.id_tal_equipo_clasifica
    left join lateral (
        select count(*)::int as total,
               count(*) filter (where coalesce(producto.periodo_cambio_dias, 0) > 0
                                  or coalesce(producto.vida_util_dias, 0) > 0)::int as programables
        from tal_equipo_producto producto
        where producto.id_tal_equipo = equipo.id
    ) refacciones on true
    where coalesce(p_referencia, '') = ''
       or equipo.descripcion ilike '%' || p_referencia || '%'
       or clasifica.descripcion ilike '%' || p_referencia || '%';
$$;

create or replace function taller.get_equipo_clasificaciones()
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', clasifica.id,
        'descripcion', clasifica.descripcion,
        'activo', clasifica.activo,
        'campos', coalesce(campos.total, 0)
    ) order by clasifica.descripcion), '[]'::jsonb)
    from tal_equipo_clasifica clasifica
    left join lateral (
        select count(*)::int as total
        from tal_equipo_detalle detalle
        where detalle.id_tal_equipo_clasifica = clasifica.id
    ) campos on true;
$$;

create or replace function taller.get_equipo_campos(p_id_tal_equipo_clasifica bigint)
returns jsonb
language sql
stable
as $$
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', detalle.id,
        'id_tal_equipo_clasifica', detalle.id_tal_equipo_clasifica,
        'id_tal_equipo_campo_tipo', detalle.id_tal_equipo_campo_tipo,
        'descripcion', detalle.descripcion,
        'orden', detalle.orden,
        'tabla', coalesce(detalle.tabla, ''),
        'columna', coalesce(detalle.columna, ''),
        'condicion', coalesce(detalle.condicion, ''),
        'obligatorio', coalesce(detalle.obligatorio, false),
        'opciones', coalesce(opciones.datos, '[]'::jsonb)
    ) order by detalle.orden, detalle.descripcion), '[]'::jsonb)
    from tal_equipo_detalle detalle
    left join lateral (
        select jsonb_agg(jsonb_build_object('id', opcion.id, 'descripcion', opcion.descripcion)
               order by opcion.orden, opcion.descripcion) as datos
        from tal_equipo_detalle_opciones relacion
        inner join tal_equipo_opciones opcion on opcion.id = relacion.id_tal_equipo_opciones
        where relacion.id_tal_equipo_detalle = detalle.id
    ) opciones on true
    where detalle.id_tal_equipo_clasifica = p_id_tal_equipo_clasifica;
$$;

comment on function taller.get_equipos_catalogo(varchar)
    is 'Resumen del catalogo estandar de equipos para Arcarius Web.';
comment on function taller.get_equipo_campos(bigint)
    is 'Definicion de campos dinamicos por clasificacion de equipo.';
