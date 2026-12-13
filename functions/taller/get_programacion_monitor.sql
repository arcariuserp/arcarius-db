/*
    Monitor unificado de programacion de servicios de taller.

    Origenes incluidos:
      - Ordenes de servicio: id_doc_tipo = 1102.
      - Cotizaciones autorizadas: id_doc_tipo = 1032 y estatus 21, 47 o 4.

    Las fechas de mantenimiento se almacenan en cuatro columnas dentro de
    doc_venta_equipo_mantenimiento. Aqui se convierten en registros para que
    cada compromiso pueda mostrarse individualmente en el monitor.
*/

drop function if exists taller.get_programacion_monitor(bigint, character varying, date, date, boolean);
drop function if exists taller.get_programacion_monitor(bigint, character varying, boolean);

create or replace function taller.get_programacion_monitor(
    _id_rh_empleado bigint,
    _referencia character varying,
    cerrada boolean
) returns json
    language plpgsql
as $$
declare
    respuesta json;
begin
    select coalesce(
        json_agg(row_to_json(datos) order by datos.fecha_programada nulls last, datos.origen, datos.folio),
        '[]'::json
    )
    into respuesta
    from (
        with ordenes as (
            select
                'ORDEN'::varchar as origen,
                'Orden de servicio'::varchar as origen_descripcion,
                orden.id,
                orden.id as id_orden,
                orden.id_doc_venta_encabezado as id_cotizacion,
                null::bigint as id_doc_venta_equipo_mantenimiento,
                orden.id_tal_equipo as id_tal_equipo,
                null::integer as numero_servicio,
                orden.fecha_entrega as fecha_programada,
                orden.fecha_entrega as fecha_orden,
                doc_tipo.prefijo || lpad(orden.folio::varchar, 7, '0') as folio,
                case
                    when cotizacion.id is null then null
                    else cotizacion_tipo.prefijo || lpad(cotizacion.folio::varchar, 7, '0')
                end as folio_cotizacion,
                orden_equipo.descripcion as equipo,
                cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno as cliente,
                rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno as empleado,
                orden.id_cliente,
                orden.id_cliente_contacto,
                orden.id_cliente_domicilio,
                orden.referencia,
                doc_estatus.descripcion as estatus,
                doc_estatus.color as estatus_color,
                null::varchar as estatus_cotizacion,
                null::varchar as estatus_cotizacion_color,
                public.sp_doc_venta_encabezado_total_select(orden.id) as total,
                coalesce((
                    select string_agg(
                        consumo_tipo.prefijo || lpad(consumo_encabezado.folio::varchar, 7, '0'),
                        '<br/>'
                    )
                    from public.doc_relacion
                        inner join public.doc_compra_encabezado as consumo_encabezado
                            on consumo_encabezado.id = doc_relacion.id_doc_compra_encabezado_destino
                        inner join public.doc_tipo as consumo_tipo
                            on consumo_tipo.id = consumo_encabezado.id_doc_tipo
                    where doc_relacion.id_doc_venta_encabezado_origen = orden.id
                ), '') as material,
                (
                    select count(doc_venta_comentario.id)
                    from public.doc_venta_comentario
                    where doc_venta_comentario.id_doc_venta_encabezado = orden.id
                ) as comentarios,
                coalesce((
                    select sum(case
                        when notificado.id is not null and notificado.leido is null then 1
                        else 0
                    end)
                    from public.doc_venta_comentario_notificado as notificado
                        inner join public.doc_venta_comentario as comentario
                            on comentario.id = notificado.id_doc_venta_comentario
                    where notificado.id_rh_empleado = _id_rh_empleado
                        and comentario.id_doc_venta_encabezado = orden.id
                ), 0) as nuevos,
                case
                    when orden.fecha_entrega is null then 'normal'
                    when orden.fecha_entrega < current_date then 'vencida'
                    when orden.fecha_entrega <= current_date + 2 then 'normal'
                    else 'programada'
                end as kpi,
                case
                    when orden.fecha_entrega is null then 'SIN_FECHA'
                    when orden.fecha_entrega < current_date then 'VENCIDA'
                    else 'ORDEN_GENERADA'
                end as estado_programacion,
                case
                    when orden.fecha_entrega is null then '#64748b'
                    when orden.fecha_entrega < current_date then '#e3165b'
                    when orden.fecha_entrega <= current_date + 2 then '#1cc91c'
                    else '#2196f3'
                end as etiqueta_color,
                case
                    when orden.fecha_entrega is null then public._fn_color_contraste('#64748b')
                    when orden.fecha_entrega < current_date then public._fn_color_contraste('#e3165b')
                    when orden.fecha_entrega <= current_date + 2 then public._fn_color_contraste('#1cc91c')
                    else public._fn_color_contraste('#2196f3')
                end as texto_color_etiqueta,
                case when extract(dow from orden.fecha_entrega) = 0 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as domingo,
                case when extract(dow from orden.fecha_entrega) = 1 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as lunes,
                case when extract(dow from orden.fecha_entrega) = 2 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as martes,
                case when extract(dow from orden.fecha_entrega) = 3 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as miercoles,
                case when extract(dow from orden.fecha_entrega) = 4 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as jueves,
                case when extract(dow from orden.fecha_entrega) = 5 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as viernes,
                case when extract(dow from orden.fecha_entrega) = 6 then '<i class="fa-solid fa-briefcase"></i> ' || orden.fecha_entrega end as sabado,
                concat('ORDEN-', orden.id) as id_programacion
            from public.doc_venta_encabezado as orden
                inner join public.doc_tipo
                    on doc_tipo.id = orden.id_doc_tipo
                inner join public.cliente
                    on cliente.id = orden.id_cliente
                inner join public.doc_estatus
                    on doc_estatus.id = orden.id_doc_estatus
                inner join public.rh_empleado
                    on rh_empleado.id = orden.id_rh_empleado
                left join public.doc_venta_encabezado as cotizacion
                    on cotizacion.id = orden.id_doc_venta_encabezado
                left join public.doc_tipo as cotizacion_tipo
                    on cotizacion_tipo.id = cotizacion.id_doc_tipo
                left join public.tal_equipo as orden_equipo
                    on orden_equipo.id = orden.id_tal_equipo
            where orden.id_doc_tipo = 1102
                and (cerrada or orden.id_doc_estatus <> 24)
                and translate(
                    concat_ws(' ',
                        cliente.nombre,
                        cliente.paterno,
                        cliente.materno,
                        rh_empleado.nombre,
                        rh_empleado.paterno,
                        rh_empleado.materno,
                        doc_tipo.prefijo || orden.folio,
                        coalesce(cotizacion_tipo.prefijo || cotizacion.folio::varchar, '')
                    ),
                    'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ',
                    'aeiouAEIOUaeiouAEIOU'
                ) ilike translate(
                    '%' || coalesce(_referencia, '') || '%',
                    'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ',
                    'aeiouAEIOUaeiouAEIOU'
                )
        ),
        compromisos as (
            select
                'COTIZACION'::varchar as origen,
                'Compromiso de cotización'::varchar as origen_descripcion,
                null::bigint as id,
                relacionado.id_orden,
                cotizacion.id as id_cotizacion,
                mantenimiento.id as id_doc_venta_equipo_mantenimiento,
                equipo.id as id_tal_equipo,
                servicio.numero_servicio,
                servicio.fecha_programada,
                relacionado.fecha_orden,
                cotizacion_tipo.prefijo || lpad(cotizacion.folio::varchar, 7, '0') as folio,
                cotizacion_tipo.prefijo || lpad(cotizacion.folio::varchar, 7, '0') as folio_cotizacion,
                equipo.descripcion as equipo,
                cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno as cliente,
                rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno as empleado,
                cotizacion.id_cliente,
                cotizacion.id_cliente_contacto,
                cotizacion.id_cliente_domicilio,
                cotizacion.referencia,
                cotizacion_estatus.descripcion as estatus,
                cotizacion_estatus.color as estatus_color,
                cotizacion_estatus.descripcion as estatus_cotizacion,
                cotizacion_estatus.color as estatus_cotizacion_color,
                public.sp_doc_venta_encabezado_total_select(cotizacion.id) as total,
                ''::varchar as material,
                0::bigint as comentarios,
                0::bigint as nuevos,
                case
                    when servicio.fecha_programada < current_date then 'vencida'
                    when servicio.fecha_programada <= current_date + 2 then 'normal'
                    else 'programada'
                end as kpi,
                case
                    when relacionado.id_orden is not null then 'REPROGRAMADA'
                    when servicio.fecha_programada < current_date then 'VENCIDA'
                    when cotizacion.id_doc_estatus = 4 then 'CONVERTIDA_SIN_ORDEN'
                    else 'PENDIENTE_ORDEN'
                end as estado_programacion,
                case
                    when relacionado.id_orden is not null then '#f59e0b'
                    when servicio.fecha_programada < current_date then '#e3165b'
                    when cotizacion.id_doc_estatus = 4 then '#dc2626'
                    when servicio.fecha_programada <= current_date + 2 then '#1cc91c'
                    else '#7c3aed'
                end as etiqueta_color,
                case
                    when relacionado.id_orden is not null then public._fn_color_contraste('#f59e0b')
                    when servicio.fecha_programada < current_date then public._fn_color_contraste('#e3165b')
                    when cotizacion.id_doc_estatus = 4 then public._fn_color_contraste('#dc2626')
                    when servicio.fecha_programada <= current_date + 2 then public._fn_color_contraste('#1cc91c')
                    else public._fn_color_contraste('#7c3aed')
                end as texto_color_etiqueta,
                case when extract(dow from servicio.fecha_programada) = 0 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as domingo,
                case when extract(dow from servicio.fecha_programada) = 1 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as lunes,
                case when extract(dow from servicio.fecha_programada) = 2 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as martes,
                case when extract(dow from servicio.fecha_programada) = 3 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as miercoles,
                case when extract(dow from servicio.fecha_programada) = 4 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as jueves,
                case when extract(dow from servicio.fecha_programada) = 5 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as viernes,
                case when extract(dow from servicio.fecha_programada) = 6 then '<i class="fa-solid fa-calendar-check"></i> ' || servicio.fecha_programada end as sabado,
                concat('COTIZACION-', mantenimiento.id, '-', servicio.numero_servicio) as id_programacion
            from public.doc_venta_encabezado as cotizacion
                inner join public.doc_tipo as cotizacion_tipo
                    on cotizacion_tipo.id = cotizacion.id_doc_tipo
                inner join public.cliente
                    on cliente.id = cotizacion.id_cliente
                inner join public.doc_estatus as cotizacion_estatus
                    on cotizacion_estatus.id = cotizacion.id_doc_estatus
                inner join public.rh_empleado
                    on rh_empleado.id = cotizacion.id_rh_empleado
                inner join public.doc_venta_equipo_mantenimiento as mantenimiento
                    on mantenimiento.id_doc_venta_encabezado = cotizacion.id
                inner join public.tal_equipo as equipo
                    on equipo.id = mantenimiento.id_tal_equipo
                cross join lateral (
                    values
                        (1, mantenimiento.servicio_1_fecha),
                        (2, mantenimiento.servicio_2_fecha),
                        (3, mantenimiento.servicio_3_fecha),
                        (4, mantenimiento.servicio_4_fecha)
                ) as servicio(numero_servicio, fecha_programada)
                left join lateral (
                    select
                        min(orden.id) as id_orden,
                        min(orden.fecha_entrega) as fecha_orden
                    from public.doc_venta_encabezado as orden
                    where orden.id_doc_tipo = 1102
                        and orden.id_doc_venta_encabezado = cotizacion.id
                        and (
                            orden.id_tal_equipo = mantenimiento.id_tal_equipo
                            or (
                                orden.id_tal_equipo is null
                                and exists (
                                    select 1
                                    from public.doc_venta_detalle as detalle
                                    where detalle.id_doc_venta_encabezado = orden.id
                                        and detalle.id_tal_equipo = mantenimiento.id_tal_equipo
                                )
                            )
                        )
                ) as relacionado on true
            where cotizacion.id_doc_tipo = 1032
                and cotizacion.id_doc_estatus in (21, 47, 4)
                and servicio.fecha_programada is not null
                and not exists (
                    select 1
                    from public.doc_venta_encabezado as orden_exacta
                    where orden_exacta.id_doc_tipo = 1102
                        and orden_exacta.id_doc_venta_encabezado = cotizacion.id
                        and orden_exacta.fecha_entrega = servicio.fecha_programada
                        and (
                            orden_exacta.id_tal_equipo = mantenimiento.id_tal_equipo
                            or (
                                orden_exacta.id_tal_equipo is null
                                and exists (
                                    select 1
                                    from public.doc_venta_detalle as detalle_exacta
                                    where detalle_exacta.id_doc_venta_encabezado = orden_exacta.id
                                        and detalle_exacta.id_tal_equipo = mantenimiento.id_tal_equipo
                                )
                            )
                        )
                )
                and translate(
                    concat_ws(' ',
                        cliente.nombre,
                        cliente.paterno,
                        cliente.materno,
                        rh_empleado.nombre,
                        rh_empleado.paterno,
                        rh_empleado.materno,
                        cotizacion_tipo.prefijo || cotizacion.folio,
                        equipo.descripcion
                    ),
                    'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ',
                    'aeiouAEIOUaeiouAEIOU'
                ) ilike translate(
                    '%' || coalesce(_referencia, '') || '%',
                    'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ',
                    'aeiouAEIOUaeiouAEIOU'
                )
        )
        select * from ordenes
        union all
        select * from compromisos
    ) as datos;

    return respuesta;
end;
$$;
