/*
  Listado financiero de proyectos.
  Mantiene el alcance y filtros de get_proyectos, incorporando los importes
  que se muestran en el resumen financiero individual de cada proyecto.
*/
create or replace function proyectos.get_proyectos_v11(
    p_id_rh_empleado bigint,
    p_descripcion varchar,
    p_incluir_cerrados boolean default false
) returns json
language sql
stable
as $$
with proyectos_filtrados as (
    select cp.id, cp.folio, cp.descripcion, cp.fecha_inicial, cp.fecha_final,
           cp.id_crm_proyecto_tipo, cp.id_doc_estatus,
           dt.prefijo, crp.registro,
           trim(concat_ws(' ', cli.nombre, cli.paterno, cli.materno)) cliente,
           cpt.descripcion tipo,
           de.descripcion estatus, de.color estatus_color,
           public._fn_color_contraste(coalesce(de.color, '#9e9e9e')) estatus_texto_color
    from crm_proyecto cp
        inner join doc_tipo dt on dt.id = 1048
        inner join crm_proyecto_tipo cpt on cpt.id = cp.id_crm_proyecto_tipo
        inner join doc_estatus de on de.id = cp.id_doc_estatus
        inner join cliente cli on cli.id = cp.id_cliente
        left join conf_registro_patronal crp on crp.id = cp.id_conf_registro_patronal
    where (cp.codigo || replace(replace(cp.descripcion, ',', ''), '.', '')
            || cli.nombre || cli.paterno || cli.materno)
            ilike '%' || replace(replace(coalesce(p_descripcion, ''), ',', ''), '.', '') || '%'
      and cp.id in (
          select ecp.id_crm_proyecto
          from rh_empleado_crm_proyecto ecp
          where ecp.id_rh_empleado = p_id_rh_empleado
      )
      and cp.id_doc_estatus in (
          select array_a_registro::bigint
          from array_a_registro(cast('{' || (select cadena from cfg_documento where id = 372) || '}' as varchar[]))
      )
      and (p_incluir_cerrados or cp.id_doc_estatus not in (24, 8))
      and cp.id_cliente not in (select valor from cfg_documento where id = 300)
), tareas as (
    select t.id_crm_proyecto, count(*) tarea_conteo
    from crm_proyecto_tarea t
        inner join proyectos_filtrados p on p.id = t.id_crm_proyecto
    group by t.id_crm_proyecto
), cotizaciones as (
    select dve.id_crm_proyecto,
           coalesce(sum(case when coalesce(dve.id_fin_moneda, 101) = 147
                    then sp_doc_venta_encabezado_select_subtotal(dve.id)
                         * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1)
                    else sp_doc_venta_encabezado_select_subtotal(dve.id) end), 0)::numeric cotizado_mxn,
           coalesce(sum(case when coalesce(dve.id_fin_moneda, 101) = 147
                    then sp_doc_venta_encabezado_select_subtotal(dve.id)
                    else sp_doc_venta_encabezado_select_subtotal(dve.id)
                         / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1) end), 0)::numeric cotizado_usd
    from doc_venta_encabezado dve
        inner join proyectos_filtrados p on p.id = dve.id_crm_proyecto
    where dve.id_doc_tipo = 1032 and dve.id_doc_estatus in (47, 4, 21)
    group by dve.id_crm_proyecto
), facturacion as (
    select dve.id_crm_proyecto,
           coalesce(sum(case when dve.id_fin_moneda = 101 then sp_doc_venta_encabezado_select_subtotal(dve.id)
                    else sp_doc_venta_encabezado_select_subtotal(dve.id)
                         * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1) end), 0)::numeric facturado_mxn,
           coalesce(sum(case when dve.id_fin_moneda = 147 then sp_doc_venta_encabezado_select_subtotal(dve.id)
                    else sp_doc_venta_encabezado_select_subtotal(dve.id)
                         / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, dve.fecha::date), 0), 1) end), 0)::numeric facturado_usd
    from doc_venta_encabezado dve
        inner join proyectos_filtrados p on p.id = dve.id_crm_proyecto
    where dve.id_doc_tipo = 1017 and dve.id_doc_estatus in (2, 5)
    group by dve.id_crm_proyecto
), cobros as (
    select dve.id_crm_proyecto,
           coalesce(sum(case when dve.id_fin_moneda = 101 then fmvr.importe / 1.16
                    else fmvr.importe * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, coalesce(fme.fecha, dve.fecha)::date), 0), 1) / 1.16 end), 0)::numeric cobrado_mxn,
           coalesce(sum(case when dve.id_fin_moneda = 147 then fmvr.importe / 1.16
                    else fmvr.importe / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, coalesce(fme.fecha, dve.fecha)::date), 0), 1) / 1.16 end), 0)::numeric cobrado_usd
    from doc_venta_encabezado dve
        inner join proyectos_filtrados p on p.id = dve.id_crm_proyecto
        inner join fin_movimiento_venta_referencia fmvr on fmvr.id_doc_venta_encabezado = dve.id
        left join fin_movimiento_encabezado fme on fme.id = fmvr.id_fin_movimiento_encabezado
    where dve.id_doc_tipo = 1017 and dve.id_doc_estatus in (2, 5)
    group by dve.id_crm_proyecto
), consumos as (
    select h.id_crm_proyecto,
           coalesce(sum(case when s.id_fin_moneda = 101 then d.cantidad * coalesce(s.costo_ml, 0)
                    else d.cantidad * coalesce(s.costo_me, 0) * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) end), 0)::numeric consumos_mxn,
           coalesce(sum(case when s.id_fin_moneda = 147 then d.cantidad * coalesce(s.costo_me, 0)
                    else d.cantidad * coalesce(s.costo_ml, 0) / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) end), 0)::numeric consumos_usd
    from doc_compra_detalle d
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join proyectos_filtrados p on p.id = h.id_crm_proyecto
        left join inv_stock_auxiliar s on s.id_doc_compra_detalle = d.id
    where h.id_doc_estatus = 14
    group by h.id_crm_proyecto
), gastos as (
    select dp.id_crm_proyecto,
           coalesce(sum(case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 101 then dp.importe
                    else dp.importe * coalesce(nullif(nullif(d.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) end), 0)::numeric gastos_mxn,
           coalesce(sum(case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 147 then dp.importe
                    else dp.importe / coalesce(nullif(nullif(d.tc, 1), 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) end), 0)::numeric gastos_usd
    from con_gasto_detalle_proyecto dp
        inner join proyectos_filtrados p on p.id = dp.id_crm_proyecto
        inner join con_gasto_detalle d on d.id = dp.id_con_gasto_detalle
        inner join con_gasto_encabezado h on h.id = d.id_con_gasto_encabezado
    where h.id_doc_estatus not in (1, 3, 29)
    group by dp.id_crm_proyecto
), servicios_base as (
    select h.id_crm_proyecto,
           coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) id_fin_moneda,
           coalesce(nullif(d.tc, 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1) tipo_cambio,
           coalesce(d.importe, case when coalesce(d.id_fin_moneda, h.id_fin_moneda, 101) = 147
                    then d.cantidad * coalesce(d.costo_me, 0) else d.cantidad * coalesce(d.costo_ml, 0) end) importe
    from doc_compra_detalle d
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join proyectos_filtrados p on p.id = h.id_crm_proyecto
        inner join inv_producto ip on ip.id = d.id_inv_producto
    where ip.id_inv_producto_tipo = 2 and h.id_doc_estatus in (2, 5, 14, 28)
    union all
    select dp.id_crm_proyecto,
           coalesce(d.id_fin_moneda, h.id_fin_moneda, 101),
           coalesce(nullif(d.tc, 0), nullif(sp_precio_tipo_cambio_ajustado(147, h.fecha::date), 0), 1),
           coalesce(dp.importe, 0)
    from doc_compra_detalle_proyecto dp
        inner join proyectos_filtrados p on p.id = dp.id_crm_proyecto
        inner join doc_compra_detalle d on d.id = dp.id_doc_compra_detalle
        inner join doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        inner join inv_producto ip on ip.id = d.id_inv_producto
    where h.id_crm_proyecto is null
      and ip.id_inv_producto_tipo = 2 and h.id_doc_estatus in (2, 5, 14, 28)
), servicios as (
    select id_crm_proyecto,
           coalesce(sum(case when id_fin_moneda = 147 then importe * tipo_cambio else importe end), 0)::numeric servicios_mxn,
           coalesce(sum(case when id_fin_moneda = 147 then importe else importe / nullif(tipo_cambio, 0) end), 0)::numeric servicios_usd
    from servicios_base
    group by id_crm_proyecto
), mano_obra as (
    select cpp.id_crm_proyecto,
           coalesce(sum(case when coalesce(cpp.id_fin_moneda, 101) = 147
                    then (cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3)
                         * coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1)
                    else cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3 end), 0)::numeric mano_obra_mxn,
           coalesce(sum(case when coalesce(cpp.id_fin_moneda, 101) = 147
                    then cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3
                    else (cpp.costo * hh.horas + cpp.costo * hh.dobles * 2 + cpp.costo * hh.triples * 3)
                         / coalesce(nullif(sp_precio_tipo_cambio_ajustado(147, hh.fecha), 0), 1) end), 0)::numeric mano_obra_usd
    from crm_proyecto_puesto cpp
        inner join proyectos_filtrados p on p.id = cpp.id_crm_proyecto
        inner join lateral proyectos.get_proyecto_horas_hombre(cpp.id_crm_proyecto) hh
            on hh.id_rh_puesto = cpp.id_rh_puesto and hh.es_real
    group by cpp.id_crm_proyecto
), datos as (
    select p.id,
           row_number() over (order by (p.fecha_final - current_date) desc) posicion,
           p.prefijo || lpad(p.folio::varchar, 7, '0') folio,
           p.registro, 'proyecto/' || p.id link, p.cliente, p.descripcion,
           p.fecha_inicial, p.fecha_final,
           case when p.fecha_final - current_date > 0 then '<i class="fa fa-arrow-up" style="color: green;"></i> '
                else '<i class="fa fa-arrow-down" style="color: red;"></i> ' end || p.fecha_final - current_date eficiencia,
           p.tipo, coalesce(t.tarea_conteo, 0) tarea_conteo,
           coalesce((select de.descripcion from doc_compra_encabezado dce
                inner join doc_estatus de on de.id = dce.id_doc_estatus
                where dce.id_doc_tipo = 1038
                  and dce.id_doc_venta_encabezado in (select dve.id from doc_venta_encabezado dve where dve.id_doc_tipo = 1032 and dve.id_crm_proyecto = p.id)
                limit 1), '') costo_estatus,
           p.estatus, p.estatus_color, p.estatus_texto_color,
           coalesce(ct.cotizado_mxn, 0) cotizado_mxn, coalesce(ct.cotizado_usd, 0) cotizado_usd,
           coalesce(cn.consumos_mxn, 0) consumos_mxn, coalesce(cn.consumos_usd, 0) consumos_usd,
           coalesce(mo.mano_obra_mxn, 0) mano_obra_mxn, coalesce(mo.mano_obra_usd, 0) mano_obra_usd,
           coalesce(g.gastos_mxn, 0) gastos_mxn, coalesce(g.gastos_usd, 0) gastos_usd,
           coalesce(s.servicios_mxn, 0) servicios_mxn, coalesce(s.servicios_usd, 0) servicios_usd,
           coalesce(f.facturado_mxn, 0) facturado_mxn, coalesce(f.facturado_usd, 0) facturado_usd,
           coalesce(co.cobrado_mxn, 0) cobrado_mxn, coalesce(co.cobrado_usd, 0) cobrado_usd,
           coalesce(ct.cotizado_mxn, 0) - coalesce(cn.consumos_mxn, 0) - coalesce(mo.mano_obra_mxn, 0) - coalesce(g.gastos_mxn, 0) - coalesce(s.servicios_mxn, 0) utilidad_mxn,
           coalesce(ct.cotizado_usd, 0) - coalesce(cn.consumos_usd, 0) - coalesce(mo.mano_obra_usd, 0) - coalesce(g.gastos_usd, 0) - coalesce(s.servicios_usd, 0) utilidad_usd
    from proyectos_filtrados p
        left join tareas t on t.id_crm_proyecto = p.id
        left join cotizaciones ct on ct.id_crm_proyecto = p.id
        left join facturacion f on f.id_crm_proyecto = p.id
        left join cobros co on co.id_crm_proyecto = p.id
        left join consumos cn on cn.id_crm_proyecto = p.id
        left join gastos g on g.id_crm_proyecto = p.id
        left join servicios s on s.id_crm_proyecto = p.id
        left join mano_obra mo on mo.id_crm_proyecto = p.id
)
select json_build_object(
    'datos', coalesce((select json_agg(row_to_json(d) order by d.fecha_final - current_date desc) from datos d), '[]'::json),
    'columnas', json_build_array(
        json_build_object('name', 'posicion', 'prop', 'posicion', 'frozen', true, 'width', 35),
        json_build_object('name', 'Folio', 'prop', 'folio', 'frozen', true, 'btnDetalle', true, 'width', 115),
        json_build_object('name', 'Descripcion', 'prop', 'descripcion', 'frozen', true, 'btnProyecto', true, 'width', 250),
        json_build_object('name', 'Cliente', 'prop', 'cliente', 'width', 180),
        json_build_object('name', 'PRproyectos.Listado.Finanzas', 'prop', 'finanzas', 'finanzas', true, 'width', 430),
        json_build_object('name', 'PRproyectos.Listado.Facturado', 'prop', 'facturado_mxn', 'facturacion', true, 'width', 150),
        json_build_object('name', 'PRproyectos.Listado.Cobrado', 'prop', 'cobrado_mxn', 'cobranza', true, 'width', 150),
        json_build_object('name', 'Inicia', 'prop', 'fecha_inicial', 'width', 95),
        json_build_object('name', 'Termina', 'prop', 'fecha_final', 'width', 95),
        json_build_object('name', 'estatus', 'prop', 'estatus', 'width', 110),
        json_build_object('name', 'tipo', 'prop', 'tipo', 'width', 150)
    )
);
$$;
