BEGIN;
DO $preflight$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'rh_empleado' AND column_name = 'licencia_vence') THEN
        RAISE EXCEPTION 'Missing public.rh_empleado.licencia_vence: verify the client schema before migration';
    END IF;
END;
$preflight$;
/*
funcion encargada de cargar la data para el calendarrio por usuario
*/

create or replace function sistema.calendario_listado(_id_rh_empleado bigint, _fecha date, _descripcion character varying, _compartidos character varying) returns json
	language plpgsql
as $$
declare
	Respuesta json;
begin
	select
		coalesce(json_agg(to_jsonb(datos) || jsonb_build_object(
            'origen', case when datos.id_crm_actividad > 0 then 'actividad' when datos.id_crm_proyecto_tarea > 0 then 'proyecto' when datos."Id" = -3 then 'licencia' else 'calendario' end,
            'origen_id', case when datos.id_crm_actividad > 0 then datos.id_crm_actividad when datos.id_crm_proyecto_tarea > 0 then datos.id_crm_proyecto_tarea when datos."Id" = -3 then datos.id_rh_empleado else datos."Id" end
        ) order by datos."StartTime"), '[]'::json)
	from (
		--==============================================================================================================
		-- Eventos programados desde el calendario de manera normal
		--==============================================================================================================
		select
			crm_calendario.id as "Id",
			-1 as id_crm_proyecto_tarea,
			-1 as id_crm_actividad,
			-1 avance,
			coalesce(crm_calendario.id_cliente_contacto, -1) as id_cliente_contacto,
			crm_calendario.id_rh_empleado,
			crm_calendario.id_crm_prioridad,
			crm_calendario.id_crm_contacto_tipo,
			crm_calendario.id_doc_estatus,
			case when crm_calendario.id_doc_estatus = 8 then '<i class="fa-regular fa-circle-check" style="font-size: large; padding-right: 5px; "></i> ' else '' end estatus_icono,
			crm_calendario.descripcion as "Subject",
			coalesce(crm_calendario.texto, '') as "Texto",
			crm_calendario.fecha_inicial as "StartTime",
			crm_calendario.fecha_final as "EndTime",
			crm_calendario.hora_inicial,
			crm_calendario.hora_final,
			crm_calendario.todo_dia,
			crm_prioridad.color as "CategoryColor",
			crm_calendario.todo_dia as "IsAllDay",
			case when crm_calendario.id_rh_empleado = _id_rh_empleado then false else true end "IsReadonly",
			crm_calendario.id_rh_empleado "ConferenceId",
			coalesce(cliente_contacto.nombre || '<br/><strong>Tel:</strong>' || cliente_contacto.tel_movil || '<br/><strong>Correo:</strong>' || cliente_contacto.correo, '') as contacto,
			'' estatus,
			'' estatus_color,
			'' imagen
		from public.crm_calendario
		    left join public.cliente_contacto on cliente_contacto.id = crm_calendario.id_cliente_contacto
		    inner join public.crm_prioridad on crm_prioridad.id = crm_calendario.id_crm_prioridad
		where
			case when coalesce(_compartidos, '') = '' then
				crm_calendario.id_rh_empleado = _id_rh_empleado
			else
				crm_calendario.id_rh_empleado in(select array_a_registro::bigint from public.array_a_registro(cast('{' || _id_rh_empleado || ',' || _compartidos || '}' as varchar[])))
			end
			and crm_calendario.descripcion ilike '%' || _descripcion || '%'
			and crm_calendario.fecha_inicial < _fecha::date + '32 days'::interval
            and coalesce(crm_calendario.fecha_final, crm_calendario.fecha_inicial + '1 day'::interval) >= _fecha::date - '31 days'::interval

		--==============================================================================================================
		-- Eventos programados desde otro usuario que compartio su evento
		--==============================================================================================================
		union all
		select
			crm_calendario.id as "Id",
			-1 as id_crm_proyecto_tarea,
			-1 as id_crm_actividad,
			-1 avance,
			coalesce(crm_calendario.id_cliente_contacto, -1) as id_cliente_contacto,
			crm_calendario.id_rh_empleado,
			crm_calendario.id_crm_prioridad,
			crm_calendario.id_crm_contacto_tipo,
			crm_calendario.id_doc_estatus,
			case when crm_calendario.id_doc_estatus = 8 then '<i class="fa-regular fa-circle-check" style="font-size: large; padding-right: 5px; "></i> ' else '' end estatus_icono,
			crm_calendario.descripcion as "Subject",
			coalesce(crm_calendario.texto, '') as "Texto",
			crm_calendario.fecha_inicial as "StartTime",
			crm_calendario.fecha_final as "EndTime",
			crm_calendario.hora_inicial,
			crm_calendario.hora_final,
			crm_calendario.todo_dia,
			(select p.color from public.crm_prioridad p where p.id = crm_calendario.id_crm_prioridad) as "CategoryColor",
			crm_calendario.todo_dia as "IsAllDay",
			case when crm_calendario.id_rh_empleado = _id_rh_empleado then false else true end "IsReadonly",
			crm_calendario_empleado.id_rh_empleado "ConferenceId",
			coalesce(cliente_contacto.nombre || '<br/><strong>Tel:</strong>' || cliente_contacto.tel_movil || '<br/><strong>Correo:</strong>' || cliente_contacto.correo, '') as contacto,
			'' estatus,
			'' estatus_color,
			encode(rh_empleado.imagen, 'base64') imagen
		from public.crm_calendario
		    inner join public.crm_calendario_empleado
		        on crm_calendario_empleado.id_crm_calendario = crm_calendario.id
		        and case when coalesce(_compartidos, '') = '' then
                    crm_calendario_empleado.id_rh_empleado = _id_rh_empleado
                else
                    crm_calendario_empleado.id_rh_empleado in(select array_a_registro::bigint from public.array_a_registro(cast('{' || _id_rh_empleado || ',' || _compartidos || '}' as varchar[])))
                end
		    inner join public.rh_empleado on rh_empleado.id = crm_calendario.id_rh_empleado
		    left join public.cliente_contacto on cliente_contacto.id = crm_calendario.id_cliente_contacto
		where
			crm_calendario.descripcion ilike '%' || _descripcion || '%'
			and crm_calendario.fecha_inicial < _fecha::date + '32 days'::interval
            and coalesce(crm_calendario.fecha_final, crm_calendario.fecha_inicial + '1 day'::interval) >= _fecha::date - '31 days'::interval
		--==============================================================================================================
		-- Buscamos las actividades que tiene fecha de terminacion, con estatus "Iniciadio" o "En Revision"
		--==============================================================================================================
		union all
		select
			-2 as "Id",
			-1 as id_crm_proyecto_tarea,
			crm_actividad.id as id_crm_actividad,
			-1 avance,
			coalesce(crm_actividad.id_cliente_contacto, -1) as id_cliente_contacto,
			crm_actividad.id_rh_empleado,
			crm_actividad.id_crm_prioridad,
			1 id_crm_contacto_tipo,
			crm_actividad.id_doc_estatus,
			'' as estatus_icono,
			crm_actividad.descripcion as "Subject",
			coalesce(crm_actividad.texto, '') as "Texto",
			crm_actividad.fecha_final::date as "StartTime",
			crm_actividad.fecha_final::date + '1 day'::interval as "EndTime",
			null hora_inicial,
			null hora_final,
			true todo_dia,
			(select p.color from public.crm_prioridad p where p.id = crm_actividad.id_crm_prioridad) as "CategoryColor",
			true as "IsAllDay",
			true "IsReadonly",
			crm_actividad.id_rh_empleado "ConferenceId",
			coalesce(cliente_contacto.nombre, '') as contacto,
			doc_estatus.descripcion estatus,
			doc_estatus.color estatus_color,
			'' imagen
		from public.crm_actividad
			inner join public.doc_estatus on doc_estatus.id = crm_actividad.id_doc_estatus
			left join public.cliente_contacto on cliente_contacto.id = crm_actividad.id_cliente_contacto
		where
			case when coalesce(_compartidos, '') = '' then
				crm_actividad.id_rh_empleado = _id_rh_empleado
			else
				crm_actividad.id_rh_empleado in(select array_a_registro::bigint from public.array_a_registro(cast('{' || _id_rh_empleado || ',' || _compartidos || '}' as varchar[])))
			end
			and crm_actividad.fecha_final is not null
			and crm_actividad.fecha_final between _fecha::date - '31 days'::interval and _fecha::date + '31 days'::interval
			and crm_actividad.id_doc_estatus in(
				49,	--POR HACER
				7,	--INICIADO
				36,	--EN REVISION
				29,	--RECHAZAR
				8	--TERMINADO
			)
		union all
		select
			-2 as "Id",
			-1 as id_crm_proyecto_tarea,
			crm_actividad.id as id_crm_actividad,
			-1 avance,
			coalesce(crm_actividad.id_cliente_contacto, -1) as id_cliente_contacto,
			crm_actividad_empleado.id_rh_empleado,
			crm_actividad.id_crm_prioridad,
			1 id_crm_contacto_tipo,
			crm_actividad.id_doc_estatus,
			'' as estatus_icono,
			crm_actividad.descripcion as "Subject",
			coalesce(crm_actividad.texto, '') as "Texto",
			crm_actividad.fecha_final::date as "StartTime",
			crm_actividad.fecha_final::date + '1 day'::interval as "EndTime",
			null hora_inicial,
			null hora_final,
			true todo_dia,
			(select p.color from public.crm_prioridad p where p.id = crm_actividad.id_crm_prioridad) as "CategoryColor",
			true as "IsAllDay",
			true "IsReadonly",
			crm_actividad_empleado.id_rh_empleado "ConferenceId",
			coalesce(cliente_contacto.nombre, '') as contacto,
			doc_estatus.descripcion estatus,
			doc_estatus.color estatus_color,
			'' imagen
		from public.crm_actividad
			inner join public.doc_estatus on doc_estatus.id = crm_actividad.id_doc_estatus
			inner join public.crm_actividad_empleado
				on crm_actividad_empleado.id_crm_actividad = crm_actividad.id
				and case when coalesce(_compartidos, '') = '' then
					crm_actividad_empleado.id_rh_empleado = _id_rh_empleado
				else
					crm_actividad_empleado.id_rh_empleado in(select array_a_registro::bigint from public.array_a_registro(cast('{' || _id_rh_empleado || ',' || _compartidos || '}' as varchar[])))
				end
			left join public.cliente_contacto on cliente_contacto.id = crm_actividad.id_cliente_contacto
		where
			crm_actividad.fecha_final is not null
			and crm_actividad.fecha_final between _fecha::date - '31 days'::interval and _fecha::date + '31 days'::interval
			and crm_actividad.id_doc_estatus in(
				49,	--POR HACER
				7,	--INICIADO
				36,	--EN REVISION
				29,	--RECHAZAR
				8	--TERMINADO
			)
		--==============================================================================================================
		-- Buscamos las tareas asignadas por medio de planeacion de proyectos
		--==============================================================================================================
		union all
		select
			-2 as "Id",
			crm_proyecto_tarea.id as id_crm_proyecto_tarea,
			-1 as id_crm_actividad,
			crm_proyecto_tarea.avance,
			-1 as id_cliente_contacto,
			nom_registro_proyecto.id_rh_empleado,
			1 id_crm_prioridad,
			1 id_crm_contacto_tipo,
			crm_proyecto_tarea.id_doc_estatus,
			'' as estatus_icono,
			'[' || substring(crm_proyecto.descripcion, 1, 20) || '] ' || crm_proyecto_tarea.descripcion as "Subject",
			coalesce(crm_proyecto_tarea.observaciones, '') as "Texto",
			crm_proyecto_tarea.fecha_inicial::date as "StartTime",
			crm_proyecto_tarea.fecha_final::date + '1 day'::interval as "EndTime",
			null hora_inicial,
			null hora_final,
			true todo_dia,
			(select p.color from public.crm_prioridad p where p.id = 1) as "CategoryColor",
			true as "IsAllDay",
			true "IsReadonly",
			nom_registro_proyecto.id_rh_empleado "ConferenceId",
			'' contacto,
			'' estatus,
			'' estatus_color,
			'' imagen
		from public.nom_registro_proyecto
			inner join public.crm_proyecto_tarea on crm_proyecto_tarea.id = nom_registro_proyecto.id_crm_proyecto_tarea
			inner join public.crm_proyecto on crm_proyecto.id = crm_proyecto_tarea.id_crm_proyecto
		where
			case when coalesce(_compartidos, '') = '' then
				nom_registro_proyecto.id_rh_empleado = _id_rh_empleado
			else
				nom_registro_proyecto.id_rh_empleado in(select array_a_registro::bigint from public.array_a_registro(cast('{' || _id_rh_empleado || ',' || _compartidos || '}' as varchar[])))
			end
			and crm_proyecto_tarea.fecha_inicial < _fecha::date + '32 days'::interval
            and crm_proyecto_tarea.fecha_final::date + '1 day'::interval > _fecha::date - '31 days'::interval

        -- License expiration is a read-only date; its source record is never moved from the calendar.
        -- licencia_vence is java.sql.Date in RH models and is confirmed by the user.
        union all
        select
            -3 as "Id", -1 as id_crm_proyecto_tarea, -1 as id_crm_actividad, -1 as avance,
            -1 as id_cliente_contacto, empleado.id as id_rh_empleado,
            1 as id_crm_prioridad, 1 as id_crm_contacto_tipo, -1 as id_doc_estatus,
            '' as estatus_icono,
            'Vencimiento de licencia: ' || concat_ws(' ', empleado.nombre, empleado.paterno) as "Subject",
            '' as "Texto", empleado.licencia_vence::date as "StartTime",
            empleado.licencia_vence::date + interval '1 day' as "EndTime",
            null as hora_inicial, null as hora_final, true as todo_dia,
            prioridad.color as "CategoryColor", true as "IsAllDay", true as "IsReadonly",
            empleado.id as "ConferenceId", '' as contacto, '' as estatus, '' as estatus_color, '' as imagen
        from public.rh_empleado empleado
        left join public.crm_prioridad prioridad on prioridad.id = 1
        where empleado.licencia_vence is not null
          and empleado.licencia_vence >= _fecha - 31
          and empleado.licencia_vence < _fecha + 32
          and (case when coalesce(_compartidos, '') = '' then empleado.id = _id_rh_empleado
               else empleado.id in (select array_a_registro::bigint from public.array_a_registro(cast('{' || _id_rh_empleado || ',' || _compartidos || '}' as varchar[]))) end)
          and ('Vencimiento de licencia: ' || concat_ws(' ', empleado.nombre, empleado.paterno)) ilike '%' || _descripcion || '%'
		order by
			"StartTime"
	) as datos
	into Respuesta;
	--==================================================================================================================
	-- Retornamos la respuesta
	--==================================================================================================================
	return Respuesta;
end;
$$;
COMMIT;
