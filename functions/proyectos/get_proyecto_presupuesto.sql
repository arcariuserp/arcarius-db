/* Comparativo de presupuesto contra compras y consumos por clasificador. */
create or replace function proyectos.get_proyecto_presupuesto(
    p_id_crm_proyecto bigint
) returns json
language sql
stable
as $$
with compras as (
    select h.id_doc_compra_clasificador id_clasificador,
           coalesce(sum(case when d.id_fin_moneda = 101 then d.cantidad * coalesce(d.costo_ml, 0)
                              else d.cantidad * coalesce(d.costo_me, 0) * sp_precio_tipo_cambio_ajustado(147, h.fecha::date) end), 0) compras_ml,
           coalesce(sum(case when d.id_fin_moneda = 147 then d.cantidad * coalesce(d.costo_me, 0)
                              else d.cantidad * coalesce(d.costo_ml, 0) / nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0) end), 0) compras_me
    from doc_compra_encabezado h
    inner join doc_compra_detalle d on d.id_doc_compra_encabezado = h.id
    where h.id_crm_proyecto = p_id_crm_proyecto
      and h.id_doc_tipo = 1008
      and h.id_doc_estatus not in (1, 3, 29)
    group by h.id_doc_compra_clasificador
), consumos as (
    select h.id_doc_compra_clasificador id_clasificador,
           coalesce(sum(case when s.id_fin_moneda = 101 then d.cantidad * coalesce(s.costo_ml, 0)
                              else d.cantidad * coalesce(s.costo_me, 0) * sp_precio_tipo_cambio_ajustado(147, h.fecha::date) end), 0) consumos_ml,
           coalesce(sum(case when s.id_fin_moneda = 147 then d.cantidad * coalesce(s.costo_me, 0)
                              else d.cantidad * coalesce(s.costo_ml, 0) / nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0) end), 0) consumos_me
    from doc_compra_encabezado h
    inner join doc_compra_detalle d on d.id_doc_compra_encabezado = h.id
    left join inv_stock_auxiliar s on s.id_doc_compra_detalle = d.id
    where h.id_crm_proyecto = p_id_crm_proyecto
      and h.id_doc_estatus = 14
    group by h.id_doc_compra_clasificador
), comparativo as (
    select c.id id_clasificador, c.descripcion clasificador,
           p.id_presupuesto, p.id_fin_moneda, p.moneda, 
           coalesce(p.presupuesto_mxn, 0) presupuesto_mxn,
           coalesce(p.presupuesto_usd, 0) presupuesto_usd,
           coalesce(co.compras_ml, 0) compras_ml, coalesce(co.compras_me, 0) compras_me,
           coalesce(cn.consumos_ml, 0) consumos_ml, coalesce(cn.consumos_me, 0) consumos_me
    from doc_compra_clasificador c
    left join (select id_doc_compra_clasificador id_clasificador, max(ppr.id) id_presupuesto,
                      max(ppr.id_fin_moneda) id_fin_moneda, max(fm.simbolo2) moneda,
                      sum(case when coalesce(ppr.id_fin_moneda, 101) = 147 then ppr.importe * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, ppr.fecha_registro::date), 0), 1) else ppr.importe end) presupuesto_mxn,
                      sum(case when coalesce(ppr.id_fin_moneda, 101) = 147 then ppr.importe else ppr.importe / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, ppr.fecha_registro::date), 0), 1) end) presupuesto_usd
               from crm_proyecto_presupuesto ppr
               left join fin_moneda fm on fm.id = ppr.id_fin_moneda
               where ppr.id_crm_proyecto = p_id_crm_proyecto
               group by ppr.id_doc_compra_clasificador) p on p.id_clasificador = c.id
    left join compras co on co.id_clasificador = c.id
    left join consumos cn on cn.id_clasificador = c.id
    where p.id_clasificador is not null or co.id_clasificador is not null or cn.id_clasificador is not null
), kpi as (
    select coalesce(sum(presupuesto_mxn), 0) presupuesto_mxn,
           coalesce(sum(presupuesto_usd), 0) presupuesto_usd,
           coalesce(sum(compras_ml), 0) compras_ml, coalesce(sum(compras_me), 0) compras_me,
           coalesce(sum(consumos_ml), 0) consumos_ml, coalesce(sum(consumos_me), 0) consumos_me
    from comparativo
)
select json_build_object(
    'kpis', json_build_object(
        'presupuesto', k.presupuesto_mxn,
        'presupuestoMxn', k.presupuesto_mxn,
        'presupuestoUsd', k.presupuesto_usd,
        'comprasMl', k.compras_ml,
        'comprasMe', k.compras_me,
        'consumosMl', k.consumos_ml,
        'consumosMe', k.consumos_me,
        'ejecutadoMl', k.compras_ml + k.consumos_ml,
        'ejecutadoMe', k.compras_me + k.consumos_me,
        'disponible', k.presupuesto_mxn - k.compras_ml - k.consumos_ml,
        'disponibleMxn', k.presupuesto_mxn - k.compras_ml - k.consumos_ml,
        'disponibleUsd', k.presupuesto_usd - k.compras_me - k.consumos_me,
        'porcentajeEjecutado', case when k.presupuesto_mxn = 0 then 0 else (k.compras_ml + k.consumos_ml) * 100 / k.presupuesto_mxn end,
        'porcentajeEjecutadoMxn', case when k.presupuesto_mxn = 0 then 0 else (k.compras_ml + k.consumos_ml) * 100 / k.presupuesto_mxn end,
        'porcentajeEjecutadoUsd', case when k.presupuesto_usd = 0 then 0 else (k.compras_me + k.consumos_me) * 100 / k.presupuesto_usd end
    ),
    'clasificadores', coalesce((select json_agg(json_build_object(
        'id', x.id_clasificador, 'id_presupuesto', x.id_presupuesto, 'clasificador', x.clasificador,
        'idFinMoneda', x.id_fin_moneda, 'moneda', x.moneda,
        'presupuesto', x.presupuesto_mxn, 'presupuestoMxn', x.presupuesto_mxn, 'presupuestoUsd', x.presupuesto_usd,
        'comprasMl', x.compras_ml, 'comprasMe', x.compras_me,
        'consumosMl', x.consumos_ml, 'consumosMe', x.consumos_me,
        'ejecutadoMl', x.compras_ml + x.consumos_ml,
        'ejecutadoMe', x.compras_me + x.consumos_me,
        'disponible', x.presupuesto_mxn - x.compras_ml - x.consumos_ml,
        'disponibleMxn', x.presupuesto_mxn - x.compras_ml - x.consumos_ml,
        'disponibleUsd', x.presupuesto_usd - x.compras_me - x.consumos_me,
        'porcentajeEjecutado', case when x.presupuesto_mxn = 0 then 0 else (x.compras_ml + x.consumos_ml) * 100 / x.presupuesto_mxn end,
        'porcentajeEjecutadoMxn', case when x.presupuesto_mxn = 0 then 0 else (x.compras_ml + x.consumos_ml) * 100 / x.presupuesto_mxn end,
        'porcentajeEjecutadoUsd', case when x.presupuesto_usd = 0 then 0 else (x.compras_me + x.consumos_me) * 100 / x.presupuesto_usd end
    ) order by x.clasificador) from comparativo x), '[]'::json)
)
from kpi k;
$$;

/* Detalle padre-hijo de compras y consumos por clasificador. */
create or replace function proyectos.get_proyecto_presupuesto_detalle(
    p_id_crm_proyecto bigint,
    p_id_clasificador bigint
) returns json
language sql
stable
as $$
with movimientos as (
    select 'Compra' tipo_movimiento, h.id id_documento, d.id id_detalle,
           dt.prefijo || lpad(h.folio::varchar, 7, '0') folio, h.fecha::date fecha,
           ip.descripcion producto, d.cantidad,
           case when d.id_fin_moneda = 101 then d.cantidad * coalesce(d.costo_ml, 0)
                else d.cantidad * coalesce(d.costo_me, 0) * sp_precio_tipo_cambio_ajustado(147, h.fecha::date) end importe_ml,
           case when d.id_fin_moneda = 147 then d.cantidad * coalesce(d.costo_me, 0)
                else d.cantidad * coalesce(d.costo_ml, 0) / nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0) end importe_me,
           dc.descripcion clasificador
    from doc_compra_encabezado h
    inner join doc_compra_detalle d on d.id_doc_compra_encabezado = h.id
    inner join doc_tipo dt on dt.id = h.id_doc_tipo
    inner join inv_producto ip on ip.id = d.id_inv_producto
    left join doc_compra_clasificador dc on dc.id = h.id_doc_compra_clasificador
    where h.id_crm_proyecto = p_id_crm_proyecto and h.id_doc_tipo = 1008
      and h.id_doc_estatus not in (1, 3, 29)
      and h.id_doc_compra_clasificador = p_id_clasificador
    union all
    select 'Consumo', h.id, d.id, dt.prefijo || lpad(h.folio::varchar, 7, '0'), h.fecha::date,
           ip.descripcion, d.cantidad,
           case when s.id_fin_moneda = 101 then d.cantidad * coalesce(s.costo_ml, 0)
                else d.cantidad * coalesce(s.costo_me, 0) * sp_precio_tipo_cambio_ajustado(147, h.fecha::date) end,
           case when s.id_fin_moneda = 147 then d.cantidad * coalesce(s.costo_me, 0)
                else d.cantidad * coalesce(s.costo_ml, 0) / nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0) end,
           dc.descripcion
    from doc_compra_encabezado h
    inner join doc_compra_detalle d on d.id_doc_compra_encabezado = h.id
    inner join doc_tipo dt on dt.id = h.id_doc_tipo
    inner join inv_producto ip on ip.id = d.id_inv_producto
    left join inv_stock_auxiliar s on s.id_doc_compra_detalle = d.id
    left join doc_compra_clasificador dc on dc.id = h.id_doc_compra_clasificador
    where h.id_crm_proyecto = p_id_crm_proyecto and h.id_doc_estatus = 14
      and h.id_doc_compra_clasificador = p_id_clasificador
)
select coalesce(json_agg(row_to_json(m) order by m.fecha desc, m.id_detalle), '[]'::json)
from movimientos m;
$$;
