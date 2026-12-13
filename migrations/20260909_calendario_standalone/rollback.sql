BEGIN;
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
		array_to_json(array_agg(row_to_json(datos)))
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
			and fecha_inicial between _fecha::date - '31 days'::interval and _fecha::date + '31 days'::interval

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
			case
				when crm_calendario.id_crm_prioridad = 1 then '#ff5722'
				when crm_calendario.id_crm_prioridad = 2 then '#ff9800'
				when crm_calendario.id_crm_prioridad = 3 then '#00bcd4'
			end as "CategoryColor",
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
			and crm_calendario.fecha_inicial between _fecha::date - '31 days'::interval and _fecha::date + '31 days'::interval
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
			1 id_crm_prioridad,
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
			doc_estatus.color as "CategoryColor",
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
			1 id_crm_prioridad,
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
			doc_estatus.color as "CategoryColor",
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
			'#9c27b0' as "CategoryColor",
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
			and crm_proyecto_tarea.fecha_inicial between _fecha::date - '31 days'::interval and _fecha::date + '31 days'::interval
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
