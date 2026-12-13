/*
funcion para carga de datos con respecto al historial de documentos de compra del proveedor seleccionado.
*/


create or replace function compra.get_proveedor_comercial(
    p_id_proveedor bigint,
    p_fecha_inicial date default null,
    p_fecha_final date default null,
    p_id_doc_tipo bigint default null,
    p_id_producto bigint default null,
    p_id_estatus bigint default null,
    p_todo boolean default false,
    p_limite integer default 25,
    p_offset integer default 0
) returns json
language sql
stable
as $$
with parametros as (
    select coalesce(p_fecha_final, current_date)::date fecha_final,
           coalesce(p_fecha_inicial, current_date - 365)::date fecha_inicial,
           greatest(coalesce(p_limite, 25), 1) limite,
           greatest(coalesce(p_offset, 0), 0) desplazamiento
), base as (
    select h.id id_documento, h.id_doc_tipo, dt.descripcion tipo, dt.prefijo,
           h.folio, h.fecha::date fecha, h.id_doc_estatus,
           coalesce(de.descripcion, '') estatus,
           d.id id_detalle, d.id_inv_producto, coalesce(p.descripcion, d.descripcion, '') producto,
           coalesce(d.cantidad, 0)::numeric cantidad,
           coalesce(d.importe, 0)::numeric importe,
           case when not coalesce(p_todo, false)
                and h.fecha::date between prm.fecha_inicial and prm.fecha_final
                then 'actual' else 'anterior' end periodo
    from doc_compra_encabezado h
    inner join doc_compra_detalle d on d.id_doc_compra_encabezado = h.id
    left join inv_producto p on p.id = d.id_inv_producto
    left join doc_tipo dt on dt.id = h.id_doc_tipo
    left join doc_estatus de on de.id = h.id_doc_estatus
    cross join parametros prm
    where h.id_proveedor = p_id_proveedor
      and h.id_doc_estatus not in (1, 3, 29)
      and (coalesce(p_todo, false)
           or h.fecha::date between prm.fecha_inicial - (prm.fecha_final - prm.fecha_inicial + 1)
                                and prm.fecha_final)
      and (p_id_doc_tipo is null or h.id_doc_tipo = p_id_doc_tipo)
      and (p_id_producto is null or d.id_inv_producto = p_id_producto)
      and (p_id_estatus is null or h.id_doc_estatus = p_id_estatus)
), actual as (
    select * from base where periodo = 'actual' or p_todo
), documentos as (
    select id_documento, id_doc_tipo, tipo, prefijo, folio, fecha, id_doc_estatus, estatus,
           sum(cantidad) cantidad, sum(importe) importe
    from actual group by id_documento, id_doc_tipo, tipo, prefijo, folio, fecha, id_doc_estatus, estatus
), kpi as (
    select coalesce(sum(importe), 0) importe_operado,
           count(distinct id_documento) documentos,
           coalesce(sum(cantidad), 0) cantidad,
           count(distinct id_inv_producto) productos,
           max(fecha) ultima_operacion
    from actual
), kpi_anterior as (
    select coalesce(sum(importe), 0) importe_operado
    from base where periodo = 'anterior'
), resumen as (
    select id_doc_tipo, coalesce(tipo, 'Sin tipo') tipo, count(*) documentos,
           sum(cantidad) cantidad, sum(importe) importe,
           case when count(*) = 0 then 0 else sum(importe) / count(*) end ticket_promedio,
           max(fecha) ultima_operacion
    from documentos group by id_doc_tipo, tipo
), productos as (
    select id_inv_producto, max(producto) producto, sum(cantidad) cantidad, sum(importe) importe,
           case when sum(sum(importe)) over () = 0 then 0
                else sum(importe) * 100 / sum(sum(importe)) over () end participacion
    from actual group by id_inv_producto
), detalle as (
    select d.id_documento, d.id_doc_tipo, d.tipo,
           d.prefijo || lpad(coalesce(d.folio, 0)::varchar, 7, '0') folio,
           d.fecha, d.id_doc_estatus, d.estatus, d.cantidad, d.importe,
           coalesce((select json_agg(json_build_object(
                    'id', x.id_inv_producto, 'producto', x.producto,
                    'cantidad', x.cantidad, 'importe', x.importe)
                order by x.producto) from actual x where x.id_documento = d.id_documento), '[]'::json) productos
    from documentos d
    order by d.fecha desc, d.id_documento desc
    limit (select limite from parametros) offset (select desplazamiento from parametros)
), saldo_cxp as (
    select coalesce(sum(total), 0) as saldo
    from (
        select
            sum(doc_compra_encabezado.importe - coalesce(pagos.importe, 0) - coalesce(spp.importe, 0) - coalesce(devoluciones.importe, 0)) as total
        from (
            select
                doc_compra_encabezado.id,
                doc_compra_encabezado.id_fin_moneda,
                doc_compra_encabezado.id_proveedor,
                doc_compra_encabezado.id_rh_empleado_solicitud,
                sum((doc_compra_detalle.importe + doc_compra_detalle_impuesto.importe) * case when coalesce(doc_tipo.id_doc_tipo_afecta, -1) > 0 then -1 else 1 end) as importe
            from doc_compra_encabezado
                inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                inner join doc_compra_detalle on doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
                inner join (
                    select
                        id_doc_compra_detalle,
                        sum(case when retencion then importe * -1 else importe end ) as importe
                    from doc_compra_detalle_impuesto
                        inner join doc_impuesto on doc_impuesto.id = doc_compra_detalle_impuesto.id_doc_impuesto group by id_doc_compra_detalle
                ) as doc_compra_detalle_impuesto on doc_compra_detalle_impuesto.id_doc_compra_detalle = doc_compra_detalle.id
                left join crm_proyecto on crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
                left join doc_cobro_sat on doc_cobro_sat.id = doc_compra_encabezado.id_doc_cobro_sat
                left join doc_cobro on doc_cobro.id_doc_cobro_sat = doc_cobro_sat.id
            where
                doc_compra_encabezado.id_proveedor = p_id_proveedor
                and doc_compra_encabezado.id_doc_tipo in (
                    select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where id = 243) || '}' as varchar[]))
                )
                and doc_compra_encabezado.id_doc_estatus in(
                    select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where id = 271) || '}' as varchar[]))
                )
            group by
                doc_compra_encabezado.id,
                doc_tipo.id,
                crm_proyecto.id,
                doc_cobro.id
            ) doc_compra_encabezado
            inner join fin_moneda on fin_moneda.id = doc_compra_encabezado.id_fin_moneda
            inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
            left join fin_programacion_pagos on fin_programacion_pagos.id_doc_compra_encabezado = doc_compra_encabezado.id
            left join rh_empleado on rh_empleado.id = doc_compra_encabezado.id_rh_empleado_solicitud
            left join (
                select
                    id_doc_compra_encabezado,
                    sum(importe) importe
                from fin_movimiento_compra_referencia
                    inner join fin_movimiento_encabezado
                        on fin_movimiento_encabezado.id = fin_movimiento_compra_referencia.id_fin_movimiento_encabezado
                        and fin_movimiento_encabezado.id_doc_estatus in(19)
                group by id_doc_compra_encabezado
            ) pagos on pagos.id_doc_compra_encabezado = doc_compra_encabezado.id
            left join lateral (
                select
                    sum(importe) as importe
                from doc_compra_anticipo_spp
                where id_doc_compra_encabezado = doc_compra_encabezado.id
            ) as spp on true
            left join lateral (
                select
                    sum(sp_doc_compra_encabezado_total_select(devolucion.id)) as importe
                from doc_compra_encabezado as devolucion
                where
                    devolucion.id_doc_compra_encabezado_devolucion = doc_compra_encabezado.id
                    and devolucion.id_doc_estatus = 2
            ) as devoluciones on true
        union all
        select
            sp_con_gasto_encabezado_saldo(con_gasto_encabezado.id) as total
        from con_gasto_encabezado
            inner join fin_moneda on fin_moneda.id = con_gasto_encabezado.id_fin_moneda
            inner join con_gasto_detalle on con_gasto_detalle.id_con_gasto_encabezado = con_gasto_encabezado.id
            left join con_gasto_detalle_proyecto on con_gasto_detalle_proyecto.id_con_gasto_detalle = con_gasto_detalle.id
            left join crm_proyecto on crm_proyecto.id = con_gasto_detalle_proyecto.id_crm_proyecto
            inner join (
                select id_con_gasto_detalle, sum(case when retencion then importe*-1 else importe end ) as importe
                from con_gasto_detalle_impuesto
                inner join doc_impuesto on doc_impuesto.id = con_gasto_detalle_impuesto.id_doc_impuesto group by id_con_gasto_detalle
            ) con_gasto_detalle_impuesto on con_gasto_detalle_impuesto.id_con_gasto_detalle = con_gasto_detalle.id
            inner join proveedor on proveedor.id = con_gasto_detalle.id_proveedor and proveedor.id = p_id_proveedor
        where
            con_gasto_encabezado.id_doc_estatus in(select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where id = 271) || '}' as varchar[])))
            and con_gasto_encabezado.id_rh_empleado is null
            and con_gasto_encabezado.id_proveedor is null
        union all
        select
            sp_con_gasto_encabezado_saldo(con_gasto_encabezado.id) as total
        from con_gasto_encabezado
            inner join fin_moneda on fin_moneda.id = con_gasto_encabezado.id_fin_moneda
            inner join con_gasto_detalle on con_gasto_detalle.id_con_gasto_encabezado = con_gasto_encabezado.id
            left join con_gasto_detalle_proyecto on con_gasto_detalle_proyecto.id_con_gasto_detalle = con_gasto_detalle.id
            left join crm_proyecto on crm_proyecto.id = con_gasto_detalle_proyecto.id_crm_proyecto
            inner join (
                select id_con_gasto_detalle, sum(case when retencion then importe*-1 else importe end ) as importe
                from con_gasto_detalle_impuesto
                inner join doc_impuesto on doc_impuesto.id = con_gasto_detalle_impuesto.id_doc_impuesto group by id_con_gasto_detalle
            ) con_gasto_detalle_impuesto on con_gasto_detalle_impuesto.id_con_gasto_detalle = con_gasto_detalle.id
            inner join proveedor on proveedor.id = con_gasto_encabezado.id_proveedor and proveedor.id = p_id_proveedor
        where
            con_gasto_encabezado.id_doc_estatus in(select array_a_registro::bigint from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where id = 271) || '}' as varchar[])))
            and con_gasto_encabezado.id_rh_empleado is null
            and con_gasto_encabezado.id_proveedor is not null
    ) as cxp
)
select json_build_object(
    'kpis', json_build_object(
        'importeOperado', k.importe_operado,
        'saldoCxp', sc.saldo,
        'documentos', k.documentos,
        'ticketPromedio', case when k.documentos = 0 then 0 else k.importe_operado / k.documentos end,
        'ultimaOperacion', k.ultima_operacion,
        'productos', k.productos,
        'productoPrincipal', coalesce((select producto from productos order by importe desc nulls last limit 1), ''),
        'variacion', case when a.importe_operado = 0 then null
                          else ((k.importe_operado - a.importe_operado) * 100 / a.importe_operado) end
    ),
    'resumenDocumentos', coalesce((select json_agg(row_to_json(r) order by r.importe desc) from resumen r), '[]'::json),
    'topProductos', coalesce((select json_agg(row_to_json(pr) order by pr.importe desc)
                              from (select * from productos order by importe desc limit 3) pr), '[]'::json),
    'estatus', coalesce((select json_agg(json_build_object('id', s.id_doc_estatus, 'descripcion', s.estatus) order by s.estatus)
                         from (select distinct id_doc_estatus, estatus from base where estatus <> '') s), '[]'::json),
    'historico', json_build_object(
        'resumenDocumentos', coalesce((select json_agg(row_to_json(r) order by r.importe desc) from resumen r), '[]'::json),
        'productos', coalesce((select json_agg(row_to_json(pr) order by pr.importe desc) from productos pr), '[]'::json),
        'documentos', coalesce((select json_agg(row_to_json(de) order by de.fecha desc, de.id_documento desc) from detalle de), '[]'::json),
        'totalDocumentos', (select count(*) from documentos),
        'limite', (select limite from parametros),
        'offset', (select desplazamiento from parametros)
    )
)
from kpi k cross join kpi_anterior a cross join saldo_cxp sc;
$$;
