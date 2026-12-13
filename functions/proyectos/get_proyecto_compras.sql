/*
Funcion para obtener los servicios asociados a un proyecto.
Los servicios se registran como partidas de compras con id_inv_producto_tipo = 2.
Si la compra tiene proyecto directo se toma la partida completa; si no tiene
proyecto, se utiliza el importe prorrateado de doc_compra_detalle_proyecto.
*/

create or replace function proyectos.get_proyecto_compras(
    p_id_crm_proyecto bigint
) returns json
language sql
stable
as $$
with servicios_base as (
    select
        d.id id_detalle,
        dt.prefijo || lpad(h.folio::varchar, 7, '0') folio,
        h.fecha::date fecha,
        p.id id_inv_producto,
        p.descripcion producto,
        d.cantidad,
        e.nombre || ' ' || e.paterno nombre_empleado,
        coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) id_fin_moneda,
        coalesce(nullif(d.tc, 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) tipo_cambio,
        coalesce(d.importe, case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 147
            then d.cantidad * coalesce(d.costo_me, 0)
            else d.cantidad * coalesce(d.costo_ml, 0)
        end) importe,
        cl.descripcion clasificador
    from doc_compra_detalle d
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join doc_tipo dt on dt.id = h.id_doc_tipo
        inner join inv_producto p on p.id = d.id_inv_producto
        left join rh_empleado e on e.id = d.id_rh_empleado_consumo
        left join doc_compra_clasificador cl on cl.id = h.id_doc_compra_clasificador
    where h.id_crm_proyecto = p_id_crm_proyecto
      and p.id_inv_producto_tipo = 2
      and h.id_doc_estatus in (2, 5, 14, 28)

    union all

    select
        d.id id_detalle,
        dt.prefijo || lpad(h.folio::varchar, 7, '0') folio,
        h.fecha::date fecha,
        p.id id_inv_producto,
        p.descripcion producto,
        d.cantidad,
        e.nombre || ' ' || e.paterno nombre_empleado,
        coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) id_fin_moneda,
        coalesce(nullif(d.tc, 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) tipo_cambio,
        coalesce(dp.importe, 0) importe,
        cl.descripcion clasificador
    from doc_compra_detalle_proyecto dp
        inner join doc_compra_detalle d on d.id = dp.id_doc_compra_detalle
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join doc_tipo dt on dt.id = h.id_doc_tipo
        inner join inv_producto p on p.id = d.id_inv_producto
        left join rh_empleado e on e.id = d.id_rh_empleado_consumo
        left join doc_compra_clasificador cl on cl.id = h.id_doc_compra_clasificador
    where h.id_crm_proyecto is null
      and dp.id_crm_proyecto = p_id_crm_proyecto
      and p.id_inv_producto_tipo = 2
      and h.id_doc_estatus in (2, 5, 14, 28)
), servicios as (
    select
        s.*,
        round(case when s.id_fin_moneda = 147 then s.importe * s.tipo_cambio else s.importe end, 2) importe_ml,
        round(case when s.id_fin_moneda = 147 then s.importe else s.importe / nullif(s.tipo_cambio, 0) end, 2) importe_me
    from servicios_base s
), resumen_servicios as (
    select
        id_inv_producto,
        max(producto) producto,
        sum(cantidad) cantidad,
        sum(importe_ml) importe_ml,
        sum(importe_me) importe_me
    from servicios
    group by id_inv_producto
), kpi as (
    select
        coalesce(sum(importe_ml), 0) importe_ml,
        coalesce(sum(importe_me), 0) importe_me,
        coalesce(sum(cantidad), 0) cantidad,
        count(*) renglones,
        count(distinct id_inv_producto) servicios,
        count(distinct clasificador) clasificadores,
        max(fecha) ultima_fecha
    from servicios
)
select json_build_object(
    'kpis', json_build_object(
        'importeMl', k.importe_ml,
        'importeMe', k.importe_me,
        'cantidad', k.cantidad,
        'renglones', k.renglones,
        'materiales', k.servicios,
        'servicios', k.servicios,
        'clasificadores', k.clasificadores,
        'ultimaFecha', k.ultima_fecha,
        'servicioMayorCosto', coalesce((select producto from resumen_servicios order by importe_ml desc nulls last limit 1), ''),
        'materialMayorCosto', coalesce((select producto from resumen_servicios order by importe_ml desc nulls last limit 1), ''),
        'costoMayorMaterialMl', coalesce((select importe_ml from resumen_servicios order by importe_ml desc nulls last limit 1), 0),
        'costoMayorServicioMl', coalesce((select importe_ml from resumen_servicios order by importe_ml desc nulls last limit 1), 0)
    ),
    'servicios', coalesce((select json_agg(row_to_json(s) order by s.fecha desc, s.id_detalle) from servicios s), '[]'::json),
    'materiales', coalesce((select json_agg(row_to_json(s) order by s.fecha desc, s.id_detalle) from servicios s), '[]'::json),
    'resumenServicios', coalesce((select json_agg(row_to_json(r) order by r.importe_ml desc) from resumen_servicios r), '[]'::json),
    'resumenMateriales', coalesce((select json_agg(row_to_json(r) order by r.importe_ml desc) from resumen_servicios r), '[]'::json)
)
from kpi k;
$$;
