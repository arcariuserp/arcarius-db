/* Gastos prorrateados asociados a un proyecto, agrupados por concepto. */
create or replace function proyectos.get_proyecto_gastos(
    p_id_crm_proyecto bigint
) returns json
language sql
stable
as $$
with gastos as (
    select
        con_gasto_encabezado.id,
        con_gasto_catalogo.descripcion concepto,
        'GTS-' || lpad(con_gasto_encabezado.id::varchar, 7, '0') folio,
        con_gasto_encabezado.fecha::date fecha,
        trim(proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno) proveedor,
        con_gasto_detalle_proyecto.importe importe,
        coalesce(con_gasto_detalle.id_fin_moneda, con_gasto_encabezado.id_fin_moneda, 101) id_fin_moneda,
        coalesce(nullif(nullif(con_gasto_detalle.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, con_gasto_encabezado.fecha::date), 0), 1) tipo_cambio,
        round(case when coalesce(con_gasto_detalle.id_fin_moneda, con_gasto_encabezado.id_fin_moneda, 101) = 147
            then con_gasto_detalle_proyecto.importe * coalesce(nullif(nullif(con_gasto_detalle.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, con_gasto_encabezado.fecha::date), 0), 1)
            else con_gasto_detalle_proyecto.importe end, 2) importe_mxn,
        round(case when coalesce(con_gasto_detalle.id_fin_moneda, con_gasto_encabezado.id_fin_moneda, 101) = 147
            then con_gasto_detalle_proyecto.importe
            else con_gasto_detalle_proyecto.importe / coalesce(nullif(nullif(con_gasto_detalle.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, con_gasto_encabezado.fecha::date), 0), 1) end, 2) importe_usd
    from public.con_gasto_detalle_proyecto
        inner join public.con_gasto_detalle
            on con_gasto_detalle.id = con_gasto_detalle_proyecto.id_con_gasto_detalle
        inner join public.con_gasto_encabezado
            on con_gasto_encabezado.id = con_gasto_detalle.id_con_gasto_encabezado
           and con_gasto_encabezado.id_doc_estatus not in (1, 3, 29)
        inner join public.proveedor
            on proveedor.id = con_gasto_detalle.id_proveedor
        inner join public.con_gasto_catalogo
            on con_gasto_catalogo.id = con_gasto_detalle.id_con_gasto_catalogo
    where con_gasto_detalle_proyecto.id_crm_proyecto = p_id_crm_proyecto
), conceptos as (
    select
        concepto,
        count(*)::integer registros,
        coalesce(sum(importe), 0)::numeric importe,
        coalesce(sum(importe_mxn), 0)::numeric importe_mxn,
        coalesce(sum(importe_usd), 0)::numeric importe_usd,
        json_agg(row_to_json(g) order by g.folio) gastos
    from gastos g
    group by concepto
), kpis as (
    select count(*)::integer registros,
           count(distinct concepto)::integer conceptos,
           coalesce(sum(importe), 0)::numeric total_gastos,
           coalesce(sum(importe_mxn), 0)::numeric total_gastos_mxn,
           coalesce(sum(importe_usd), 0)::numeric total_gastos_usd
    from gastos
)
select json_build_object(
    'kpis', (select json_build_object(
        'registros', k.registros,
        'conceptos', k.conceptos,
        'totalGastos', k.total_gastos,
        'totalGastosMxn', k.total_gastos_mxn,
        'totalGastosUsd', k.total_gastos_usd
    ) from kpis k),
    'conceptos', coalesce((
        select json_agg(json_build_object(
            'concepto', c.concepto,
            'registros', c.registros,
            'importe', c.importe,
            'importeMxn', c.importe_mxn,
            'importeUsd', c.importe_usd,
            'gastos', c.gastos
        ) order by c.importe desc, c.concepto)
        from conceptos c
    ), '[]'::json),
    'gastos', coalesce((select json_agg(row_to_json(g) order by g.concepto, g.folio) from gastos g), '[]'::json)
);
$$;
