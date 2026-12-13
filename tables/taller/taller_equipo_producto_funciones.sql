/*
    Funciones de consulta utilizadas por Arcarius Web para administrar las
    refacciones y materiales estandarizados por equipo.
*/

create schema if not exists taller;

create or replace function taller.get_equipos_productos(
    p_referencia varchar default ''
)
returns jsonb
language sql
stable
as $$
    select coalesce(
        jsonb_agg(to_jsonb(datos) order by datos.descripcion),
        '[]'::jsonb
    )
    from (
        select
            equipo.id,
            equipo.descripcion,
            clasifica.descripcion as clasificacion,
            count(relacion.id)::integer as productos,
            count(relacion.id) filter (
                where relacion.periodo_cambio_dias is not null
                   or relacion.vida_util_dias is not null
            )::integer as productos_programables
        from tal_equipo equipo
        inner join tal_equipo_clasifica clasifica
            on clasifica.id = equipo.id_tal_equipo_clasifica
        left join tal_equipo_producto relacion
            on relacion.id_tal_equipo = equipo.id
        where coalesce(clasifica.activo, true)
          and concat_ws(
                ' ',
                equipo.descripcion,
                clasifica.descripcion,
                equipo.codigo,
                equipo.marca,
                equipo.modelo,
                equipo.serie
              ) ilike '%' || coalesce(p_referencia, '') || '%'
        group by equipo.id, equipo.descripcion, clasifica.descripcion
    ) datos;
$$;

create or replace function taller.get_equipo_productos(
    p_id_tal_equipo bigint
)
returns jsonb
language sql
stable
as $$
    select coalesce(
        jsonb_agg(to_jsonb(datos) order by datos.descripcion),
        '[]'::jsonb
    )
    from (
        select
            relacion.id,
            relacion.id_tal_equipo,
            relacion.id_inv_producto,
            relacion.cantidad,
            relacion.periodo_cambio_dias,
            relacion.vida_util_dias,
            producto.descripcion,
            coalesce(codigo.codigo, '') as codigo
        from tal_equipo_producto relacion
        inner join inv_producto producto
            on producto.id = relacion.id_inv_producto
        left join lateral (
            select min(producto_codigo.codigo) as codigo
            from inv_producto_codigo producto_codigo
            where producto_codigo.id_inv_producto = producto.id
        ) codigo on true
        where relacion.id_tal_equipo = p_id_tal_equipo
    ) datos;
$$;

comment on function taller.get_equipos_productos(varchar) is
    'Listado de equipos con totales de refacciones configuradas para Arcarius Web.';

comment on function taller.get_equipo_productos(bigint) is
    'Listado de productos, cantidades y parametros preventivos de un equipo.';
