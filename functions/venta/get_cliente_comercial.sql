/*
 * Historial comercial de un cliente.
 * La funcion concentra KPIs, resumen por tipo, productos y detalle paginado
 * para que Angular no tenga que filtrar ni agrupar documentos en memoria.
 */
create or replace function venta.get_cliente_comercial(
    p_id_cliente bigint,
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
    from doc_venta_encabezado h
    inner join doc_venta_detalle d on d.id_doc_venta_encabezado = h.id
    left join inv_producto p on p.id = d.id_inv_producto
    left join doc_tipo dt on dt.id = h.id_doc_tipo
    left join doc_estatus de on de.id = h.id_doc_estatus
    cross join parametros prm
    where h.id_cliente = p_id_cliente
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
), saldo_cxc as (
    select coalesce(sum(
        case when dt.id_doc_tipo_comprobante_sat = 2 then
            sp_doc_venta_encabezado_saldo(h.id) * -1
        else
            sp_doc_venta_encabezado_saldo(h.id)
        end
    ), 0) saldo
    from doc_venta_encabezado h
    inner join fin_moneda fm on fm.id = h.id_fin_moneda
    inner join cliente c on c.id = h.id_cliente
    inner join doc_tipo dt on dt.id = h.id_doc_tipo
    inner join doc_estatus de on de.id = h.id_doc_estatus
    inner join doc_venta_estatus dve on dve.id_doc_venta_encabezado = h.id
        and dve.id_doc_estatus = h.id_doc_estatus
    left join fin_programacion_cobros fpc on fpc.id_doc_venta_encabezado = h.id
        and fpc.id_doc_estatus = 27
    where dt.id_doc_tipo_comprobante = 3
      and h.id_cliente = p_id_cliente
      and h.id_doc_estatus in (
          select array_a_registro::bigint
          from array_a_registro(cast('{' || (select cadena::varchar from cfg_documento where id = 320) || '}' as varchar[]))
      )
)
select json_build_object(
    'kpis', json_build_object(
        'importeOperado', k.importe_operado,
        'saldoCxc', sc.saldo,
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
from kpi k cross join kpi_anterior a cross join saldo_cxc sc;
$$;
