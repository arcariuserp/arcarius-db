/*
funcion para mostra la información de las ordenes de servicio que se tienen programadas con base en fecha_entrega.
Esta información se visualizar en una tabla con los dias de la semana y se colocan las ordenes de servicio que se deberan estar
terminando en la fecha de entrega indicada.
*/

drop function if exists taller.get_ordenservicios(_id_rh_empleado bigint, _referencia character varying);
create or replace function taller.get_ordenservicios(_id_rh_empleado bigint, _referencia character varying, cerrada boolean) returns json
	language plpgsql
as $$
declare
	Respuesta json;
begin
    --==================================================================================================================
    -- Nombre: Jose Angeles
    -- Fecha: 2024-09-10
    -- observacion: Ontenemos listado de ordenes de Servicios para el modulo de Taller
    --==================================================================================================================
    -- Procesamos la informacion y convertimos a formato JSon
    --==================================================================================================================
    select
        json_agg(row_to_json(datos))
    from (
        select
            doc_venta_encabezado.id,
            doc_tipo.prefijo || lpad(doc_venta_encabezado.folio::varchar, 7, '0') folio,
            string_agg(consumo_tipo.prefijo || lpad(consumo_encabezado.folio::varchar, 7, '0'), '<br/>') as material,
            doc_venta_encabezado.fecha::date as fecha,
            doc_estatus.descripcion as estatus,
            doc_estatus.color as estatus_color,
            cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno as cliente,
            rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno as empleado,
            public.sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id) total,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 0 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as domingo,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 1 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as lunes,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 2 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as martes,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 3 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as miercoles,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 4 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as jueves,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 5 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as viernes,
            case when extract(dow from doc_venta_encabezado.fecha_entrega) = 6 then '<i class="fa-solid fa-briefcase"></i> ' || doc_venta_encabezado.fecha_entrega end as sabado,

			case
			    when doc_venta_encabezado.fecha_entrega < current_date then '#e3165b'
			    when doc_venta_encabezado.fecha_entrega between current_date and (current_date + '2 days'::interval)  then '#1cc91c'
			    when doc_venta_encabezado.fecha_entrega > (current_date + '2 days'::interval)  then '#2196f3'
			end as etiqueta_color,
			case
			    when doc_venta_encabezado.fecha_entrega < current_date then public._fn_color_contraste('#e3165b')
			    when doc_venta_encabezado.fecha_entrega between current_date and (current_date + '2 days'::interval)  then public._fn_color_contraste('#1cc91c')
			    when doc_venta_encabezado.fecha_entrega > (current_date + '2 days'::interval) then public._fn_color_contraste('#2196f3')
			end as texto_color_etiqueta,
			(
			    select count(doc_venta_comentario.id)
			    from public.doc_venta_comentario
			    where doc_venta_comentario.id_doc_venta_encabezado = doc_venta_encabezado.id
			) comentarios,
			(
                select sum(case when doc_venta_comentario_notificado.id is not null and doc_venta_comentario_notificado.leido is null then 1 else 0 end)
                from public.doc_venta_comentario_notificado
                    inner join public.doc_venta_comentario on doc_venta_comentario.id = doc_venta_comentario_notificado.id_doc_venta_comentario
                where
                    doc_venta_comentario_notificado.id_rh_empleado = _id_rh_empleado
                    and doc_venta_comentario.id_doc_venta_encabezado = doc_venta_encabezado.id
            ) nuevos,
            case
			    when doc_venta_encabezado.fecha_entrega < current_date then 'vencida'
			    when doc_venta_encabezado.fecha_entrega between current_date and (current_date + '2 days'::interval)  then 'normal'
			    when doc_venta_encabezado.fecha_entrega > (current_date + '2 days'::interval) then 'programada'
			end as kpi
        from public.doc_venta_encabezado
            inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
            inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
            inner join public.doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
            inner join public.rh_empleado on rh_empleado.id = doc_venta_encabezado.id_rh_empleado
            left join public.doc_relacion on doc_relacion.id_doc_venta_encabezado_origen = doc_venta_encabezado.id
            left join public.doc_compra_encabezado as consumo_encabezado on consumo_encabezado.id = doc_relacion.id_doc_compra_encabezado_destino
            left join public.doc_tipo as consumo_tipo on consumo_tipo.id = consumo_encabezado.id_doc_tipo
        where
            doc_venta_encabezado.id_doc_tipo = 1102
            and case when cerrada then true else doc_venta_encabezado.id_doc_estatus not in(24) end
            and translate(
                cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno
                || rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno,
                'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ',
                'aeiouAEIOUaeiouAEIOU'
            )
            ilike translate(
                '%' || _referencia || '%',
                'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ',
                'aeiouAEIOUaeiouAEIOU'
            )
        group by
            doc_venta_encabezado.id,
            doc_tipo.id,
            doc_estatus.id,
            cliente.id,
            rh_empleado.id
        order by
            doc_venta_encabezado.fecha_entrega
    ) as datos
    into Respuesta;
    --==================================================================================================================
	-- Devolvemos respuesta basica, con posible vacio JSon []
	--==================================================================================================================
    return coalesce(Respuesta, '[]');
end;
$$;