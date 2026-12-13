/* Resumen financiero individual del proyecto. Las compras se muestran como
   indicador informativo, pero no reducen la utilidad. */
create or replace function proyectos.get_proyecto_resumen_financiero(
    p_id_crm_proyecto bigint
) returns json
language sql
stable
as $$
with cotizaciones_detalle as (
    select
        dve.id,
        doc_tipo.prefijo || lpad(dve.folio::varchar, 7, '0') folio,
        dve.fecha::date fecha,
        coalesce(dve.id_fin_moneda, 101) id_fin_moneda,
        coalesce(fin_moneda.simbolo, case when coalesce(dve.id_fin_moneda, 101) = 147 then 'USD' else 'MXN' end) moneda,
        doc_estatus.descripcion estatus,
        sp_doc_venta_encabezado_select_subtotal(dve.id)::numeric importe,
        coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1)::numeric tipo_cambio,
        round(case when coalesce(dve.id_fin_moneda, 101) = 147
            then sp_doc_venta_encabezado_select_subtotal(dve.id) * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1)
            else sp_doc_venta_encabezado_select_subtotal(dve.id) end, 2)::numeric importe_mxn,
        round(case when coalesce(dve.id_fin_moneda, 101) = 147
            then sp_doc_venta_encabezado_select_subtotal(dve.id)
            else sp_doc_venta_encabezado_select_subtotal(dve.id) / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1) end, 2)::numeric importe_usd
    from doc_venta_encabezado dve
        inner join doc_tipo on doc_tipo.id = dve.id_doc_tipo
        left join doc_estatus on doc_estatus.id = dve.id_doc_estatus
        left join fin_moneda on fin_moneda.id = dve.id_fin_moneda
    where dve.id_crm_proyecto = p_id_crm_proyecto
      and dve.id_doc_tipo = 1032
      and dve.id_doc_estatus in (47, 4, 21)
), cotizaciones as (
    select
        coalesce(sum(importe_mxn), 0)::numeric cotizado_mxn,
        coalesce(sum(importe_usd), 0)::numeric cotizado_usd
    from cotizaciones_detalle
), facturas_detalle as (
    select
        dve.id,
        doc_tipo.prefijo || lpad(dve.folio::varchar, 7, '0') folio,
        dve.fecha::date fecha,
        coalesce(dve.id_fin_moneda, 101) id_fin_moneda,
        coalesce(fin_moneda.simbolo, case when coalesce(dve.id_fin_moneda, 101) = 147 then 'USD' else 'MXN' end) moneda,
        doc_estatus.descripcion estatus,
        sp_doc_venta_encabezado_select_subtotal(dve.id)::numeric importe,
        coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1)::numeric tipo_cambio,
        round(case when coalesce(dve.id_fin_moneda, 101) = 147
            then sp_doc_venta_encabezado_select_subtotal(dve.id) * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1)
            else sp_doc_venta_encabezado_select_subtotal(dve.id) end, 2)::numeric importe_mxn,
        round(case when coalesce(dve.id_fin_moneda, 101) = 147
            then sp_doc_venta_encabezado_select_subtotal(dve.id)
            else sp_doc_venta_encabezado_select_subtotal(dve.id) / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1) end, 2)::numeric importe_usd
    from doc_venta_encabezado dve
        inner join doc_tipo on doc_tipo.id = dve.id_doc_tipo
        left join doc_estatus on doc_estatus.id = dve.id_doc_estatus
        left join fin_moneda on fin_moneda.id = dve.id_fin_moneda
    where dve.id_crm_proyecto = p_id_crm_proyecto
      and dve.id_doc_tipo = 1017
      and dve.id_doc_estatus in (2, 5)
), facturacion as (
    select coalesce(sum(importe_mxn), 0)::numeric facturado_mxn,
           coalesce(sum(importe_usd), 0)::numeric facturado_usd
    from facturas_detalle
), cobros as (
    select
        coalesce(sum(case when dve.id_fin_moneda = 101 then fmvr.importe / 1.16
                          else fmvr.importe * sp_precio_tipo_cambio_ajustado(147, coalesce(fme.fecha, dve.fecha)::date) / 1.16 end), 0)::numeric cobrado_mxn,
        coalesce(sum(case when dve.id_fin_moneda = 147 then fmvr.importe / 1.16
                          else fmvr.importe / nullif(sp_precio_tipo_cambio_ajustado(147, coalesce(fme.fecha, dve.fecha)::date), 0) / 1.16 end), 0)::numeric cobrado_usd
    from doc_venta_encabezado dve
        inner join fin_movimiento_venta_referencia fmvr
            on fmvr.id_doc_venta_encabezado = dve.id
        left join fin_movimiento_encabezado fme
            on fme.id = fmvr.id_fin_movimiento_encabezado
    where dve.id_crm_proyecto = p_id_crm_proyecto
      and dve.id_doc_tipo = 1017
      and dve.id_doc_estatus in (2, 5)
), consumos as (
    select
        coalesce(sum(case when s.id_fin_moneda = 101 then d.cantidad * coalesce(s.costo_ml, 0)
                          else d.cantidad * coalesce(s.costo_me, 0) * sp_precio_tipo_cambio_ajustado(147, h.fecha::date) end), 0)::numeric consumos_mxn,
        coalesce(sum(case when s.id_fin_moneda = 147 then d.cantidad * coalesce(s.costo_me, 0)
                          else d.cantidad * coalesce(s.costo_ml, 0) / nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0) end), 0)::numeric consumos_usd
    from doc_compra_detalle d
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        left join inv_stock_auxiliar s on s.id_doc_compra_detalle = d.id
    where h.id_crm_proyecto = p_id_crm_proyecto
      and h.id_doc_estatus = 14
), gastos as (
    select
        coalesce(sum(case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 101 then dp.importe
                          else dp.importe * coalesce(nullif(nullif(d.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) end), 0)::numeric gastos_mxn,
        coalesce(sum(case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 147 then dp.importe
                          else dp.importe / coalesce(nullif(nullif(d.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) end), 0)::numeric gastos_usd
    from con_gasto_detalle_proyecto dp
        inner join con_gasto_detalle d on d.id = dp.id_con_gasto_detalle
        inner join con_gasto_encabezado h on h.id = d.id_con_gasto_encabezado
    where dp.id_crm_proyecto = p_id_crm_proyecto
      and h.id_doc_estatus not in (1, 3, 29)
), servicios_base as (
    select
        coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) id_fin_moneda,
        coalesce(nullif(d.tc, 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) tipo_cambio,
        coalesce(d.importe, case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 147
            then d.cantidad * coalesce(d.costo_me, 0)
            else d.cantidad * coalesce(d.costo_ml, 0)
        end) importe
    from doc_compra_detalle d
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join inv_producto p on p.id = d.id_inv_producto
    where h.id_crm_proyecto = p_id_crm_proyecto
      and p.id_inv_producto_tipo = 2
      and h.id_doc_estatus in (2, 5, 14, 28)

    union all

    select
        coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) id_fin_moneda,
        coalesce(nullif(d.tc, 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) tipo_cambio,
        coalesce(dp.importe, 0) importe
    from doc_compra_detalle_proyecto dp
        inner join doc_compra_detalle d on d.id = dp.id_doc_compra_detalle
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join inv_producto p on p.id = d.id_inv_producto
    where h.id_crm_proyecto is null
      and dp.id_crm_proyecto = p_id_crm_proyecto
      and p.id_inv_producto_tipo = 2
      and h.id_doc_estatus in (2, 5, 14, 28)
), servicios as (
    select
        coalesce(sum(case when id_fin_moneda = 147 then importe * tipo_cambio else importe end), 0)::numeric servicios_mxn,
        coalesce(sum(case when id_fin_moneda = 147 then importe else importe / nullif(tipo_cambio, 0) end), 0)::numeric servicios_usd
    from servicios_base
), mano_obra as (
    select
        coalesce(sum(case when coalesce(cpp.id_fin_moneda, 101) = 147
            then (cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3)
                * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1)
            else cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3 end), 0)::numeric mano_obra_mxn,
        coalesce(sum(case when coalesce(cpp.id_fin_moneda, 101) = 147
            then cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3
            else (cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3)
                / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1) end), 0)::numeric mano_obra_usd
    from crm_proyecto_puesto cpp
        inner join proyectos.get_proyecto_horas_hombre(p_id_crm_proyecto) hh
            on hh.id_rh_puesto = cpp.id_rh_puesto
    where cpp.id_crm_proyecto = p_id_crm_proyecto
      and hh.es_real
), compras as (
    select
        coalesce(sum(case when d.id_fin_moneda = 101 then d.cantidad * coalesce(d.costo_ml, 0)
                          else d.cantidad * coalesce(d.costo_me, 0) * sp_precio_tipo_cambio_ajustado(147, h.fecha::date) end), 0)::numeric compras_mxn,
        coalesce(sum(case when d.id_fin_moneda = 147 then d.cantidad * coalesce(d.costo_me, 0)
                          else d.cantidad * coalesce(d.costo_ml, 0) / nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0) end), 0)::numeric compras_usd
    from doc_compra_detalle d
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join inv_producto p on p.id = d.id_inv_producto
    where h.id_crm_proyecto = p_id_crm_proyecto
      and h.id_doc_tipo = 1008
      and p.id_inv_producto_tipo is distinct from 2
      and h.id_doc_estatus not in (1, 3, 29)
), totales as (
    select
        c.cotizado_mxn, c.cotizado_usd,
        f.facturado_mxn, f.facturado_usd,
        co.cobrado_mxn, co.cobrado_usd,
        cn.consumos_mxn, cn.consumos_usd,
        g.gastos_mxn, g.gastos_usd,
        s.servicios_mxn, s.servicios_usd,
        mo.mano_obra_mxn, mo.mano_obra_usd,
        cp.compras_mxn, cp.compras_usd
    from cotizaciones c cross join facturacion f cross join cobros co
        cross join consumos cn cross join gastos g cross join servicios s
        cross join mano_obra mo cross join compras cp
)
select json_build_object(
    'kpis', json_build_object(
        'cotizadoMxn', t.cotizado_mxn,
        'cotizadoUsd', t.cotizado_usd,
        'facturadoMxn', t.facturado_mxn,
        'facturadoUsd', t.facturado_usd,
        'cobradoMxn', t.cobrado_mxn,
        'cobradoUsd', t.cobrado_usd,
        'pendienteCobrarMxn', greatest(t.facturado_mxn - t.cobrado_mxn, 0),
        'pendienteCobrarUsd', greatest(t.facturado_usd - t.cobrado_usd, 0),
        'consumosMxn', t.consumos_mxn,
        'consumosUsd', t.consumos_usd,
        'manoObraMxn', t.mano_obra_mxn,
        'manoObraUsd', t.mano_obra_usd,
        'gastosMxn', t.gastos_mxn,
        'gastosUsd', t.gastos_usd,
        'serviciosMxn', t.servicios_mxn,
        'serviciosUsd', t.servicios_usd,
        'comprasMxn', t.compras_mxn,
        'comprasUsd', t.compras_usd,
        'utilidadMxn', t.cotizado_mxn - t.consumos_mxn - t.mano_obra_mxn - t.gastos_mxn - t.servicios_mxn,
        'utilidadUsd', t.cotizado_usd - t.consumos_usd - t.mano_obra_usd - t.gastos_usd - t.servicios_usd,
        'porcentajeFacturadoMxn', case when t.cotizado_mxn = 0 then 0 else t.facturado_mxn * 100 / t.cotizado_mxn end,
        'porcentajeFacturadoUsd', case when t.cotizado_usd = 0 then 0 else t.facturado_usd * 100 / t.cotizado_usd end,
        'porcentajeCobradoMxn', case when t.cotizado_mxn = 0 then 0 else t.cobrado_mxn * 100 / t.cotizado_mxn end,
        'porcentajeCobradoUsd', case when t.cotizado_usd = 0 then 0 else t.cobrado_usd * 100 / t.cotizado_usd end
    ),
    'cotizaciones', coalesce((
        select json_agg(json_build_object(
            'id', c.id,
            'folio', c.folio,
            'fecha', c.fecha,
            'idFinMoneda', c.id_fin_moneda,
            'moneda', c.moneda,
            'estatus', c.estatus,
            'importe', c.importe,
            'importeMxn', c.importe_mxn,
            'importeUsd', c.importe_usd,
            'tipoCambio', c.tipo_cambio
        ) order by c.fecha desc, c.id desc)
        from cotizaciones_detalle c
    ), '[]'::json),
    'facturas', coalesce((
        select json_agg(json_build_object(
            'id', f.id,
            'folio', f.folio,
            'fecha', f.fecha,
            'idFinMoneda', f.id_fin_moneda,
            'moneda', f.moneda,
            'estatus', f.estatus,
            'importe', f.importe,
            'importeMxn', f.importe_mxn,
            'importeUsd', f.importe_usd,
            'tipoCambio', f.tipo_cambio
        ) order by f.fecha desc, f.id desc)
        from facturas_detalle f
    ), '[]'::json)
)
from totales t;
$$;
