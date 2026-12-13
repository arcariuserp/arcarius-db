/*
 * Consumos de materiales asociados a un proyecto.
 * Regresa el detalle en moneda local/extranjera y KPIs para seguimiento de costos.
 */
create or replace function proyectos.get_proyecto_consumos(
    p_id_crm_proyecto bigint
) returns json
language sql
stable
as $$
with consumos as (
    select
        crm_proyecto.descripcion proyecto,
        doc_compra_detalle.id id_detalle,
        doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0') folio,
        doc_compra_encabezado.fecha::date fecha,
        inv_producto.id id_inv_producto,
        inv_producto.descripcion producto,
        coalesce(inv_division_catalogo.descripcion, 'Sin división') division,
        doc_compra_detalle.cantidad,
        rh_empleado.nombre || ' ' || rh_empleado.paterno nombre_empleado,
        round(case when inv_stock_auxiliar.id_fin_moneda = 101 then
            doc_compra_detalle.cantidad * coalesce(inv_stock_auxiliar.costo_ml, 0)
        else
            doc_compra_detalle.cantidad * coalesce(inv_stock_auxiliar.costo_me, 0)
                * sp_precio_tipo_cambio_ajustado(147, doc_compra_encabezado.fecha::date)
        end, 2) importe_ml,
        round(case when inv_stock_auxiliar.id_fin_moneda = 147 then
            doc_compra_detalle.cantidad * coalesce(inv_stock_auxiliar.costo_me, 0)
        else
            doc_compra_detalle.cantidad * coalesce(inv_stock_auxiliar.costo_ml, 0)
                / nullif(sp_precio_tipo_cambio_ajustado(147, doc_compra_encabezado.fecha::date), 0)
        end, 2) importe_me,
        doc_compra_clasificador.descripcion clasificador
    from doc_compra_detalle
    inner join doc_compra_encabezado
        on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
    inner join doc_tipo
        on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
    inner join crm_proyecto
        on crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
    inner join inv_producto
        on inv_producto.id = doc_compra_detalle.id_inv_producto
    left join inv_stock_auxiliar
        on inv_stock_auxiliar.id_doc_compra_detalle = doc_compra_detalle.id
    left join doc_compra_detalle_division
        on doc_compra_detalle_division.id_doc_compra_detalle = doc_compra_detalle.id
    left join inv_division_catalogo
        on inv_division_catalogo.id = doc_compra_detalle_division.id_inv_division_catalogo
    left join rh_empleado
        on rh_empleado.id = doc_compra_detalle.id_rh_empleado_consumo
    left join doc_compra_clasificador
        on doc_compra_clasificador.id = doc_compra_encabezado.id_doc_compra_clasificador
    where doc_compra_encabezado.id_crm_proyecto = p_id_crm_proyecto
      and doc_compra_encabezado.id_doc_estatus in (14)
), resumen_materiales as (
    select id_inv_producto, max(producto) producto,
           sum(cantidad) cantidad, sum(importe_ml) importe_ml, sum(importe_me) importe_me
    from consumos
    group by id_inv_producto
), resumen_divisiones as (
    select division,
           sum(cantidad) cantidad, sum(importe_ml) importe_ml, sum(importe_me) importe_me
    from consumos
    group by division
), kpi as (
    select coalesce(sum(importe_ml), 0) importe_ml,
           coalesce(sum(importe_me), 0) importe_me,
           coalesce(sum(cantidad), 0) cantidad,
           count(*) renglones,
           count(distinct id_inv_producto) materiales,
           count(distinct clasificador) clasificadores,
           max(fecha) ultima_fecha
    from consumos
)
select json_build_object(
    'kpis', json_build_object(
        'importeMl', k.importe_ml,
        'importeMe', k.importe_me,
        'cantidad', k.cantidad,
        'renglones', k.renglones,
        'materiales', k.materiales,
        'clasificadores', k.clasificadores,
        'ultimaFecha', k.ultima_fecha,
        'materialMayorCosto', coalesce((select producto from resumen_materiales order by importe_ml desc nulls last limit 1), ''),
        'costoMayorMaterialMl', coalesce((select importe_ml from resumen_materiales order by importe_ml desc nulls last limit 1), 0),
        'concentracionTop3', case when k.importe_ml = 0 then 0 else
            (select coalesce(sum(importe_ml), 0) * 100 / k.importe_ml
             from (select importe_ml from resumen_materiales order by importe_ml desc limit 3) top3) end
    ),
    'materiales', coalesce((select json_agg(row_to_json(c) order by c.fecha desc, c.id_detalle) from consumos c), '[]'::json),
    'resumenMateriales', coalesce((select json_agg(row_to_json(m) order by m.importe_ml desc) from resumen_materiales m), '[]'::json),
    'resumenDivisiones', coalesce((select json_agg(row_to_json(d) order by d.importe_ml desc) from resumen_divisiones d), '[]'::json)
)
from kpi k;
$$;
