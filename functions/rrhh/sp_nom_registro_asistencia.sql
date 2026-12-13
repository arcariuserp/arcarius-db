/*
funcion para obtener el ultimo registro de asistencia de un empleado
*/
create function rrhh.sp_nom_registro_asistencia(_id_rh_empleado bigint, _id_crm_proyecto bigint, _fecha date, _hora time without time zone) returns jsonb
	language plpgsql
as $$
declare
	IdAnterior bigint;
	Registro record;
	PermiteDuplicar boolean = false;
	Mensajes varchar = '';
	Informacion varchar = '';
	NumeroMensaje int = -1;
begin
	--==================================================================================================================
	-- Registro de asistencia de empleados
	--==================================================================================================================
	-- Revision el ultimo Contrato
	--==================================================================================================================
	if (select valor from cfg_documento where id = 58) = 1 then
		if  coalesce((select id
			from rh_contrato_empleado
			where
				id_rh_empleado = _id_rh_empleado
				and _fecha between fecha_inicia and coalesce(fecha_termina, current_date + '1 day'::interval)
			order by id desc
			limit 1), -1) < 0
		then
			raise exception SQLSTATE 'E0002' using
			message = '<span style="font-size:24px">' ||
				'No tienes contrato activo' ||
				'<br><font color=#8B0000><b>Posibles Solucion:</b></font> Verificar con recursos humanos.' ||
				'</span>';
		end if;
	end if;
	--==================================================================================================================
	PermiteDuplicar := coalesce((select case when valor = 0 then false else true end from cfg_documento where id = 158), false);
	-- Obtenemos el Id del registro de entrada que aun no tiene salida
	--==================================================================================================================
	IdAnterior := coalesce((select id from nom_registro where sale is null and id_rh_empleado = _id_rh_empleado), -1);
	--==================================================================================================================
	-- Si tenemos registro del dia y no permite duplicar excepcion
	--==================================================================================================================
	if
		(select count(id) from nom_registro
		where id_rh_empleado = _id_rh_empleado and entra::date = _fecha and sale is not null) > 0
		and not PermiteDuplicar
	then
		raise exception SQLSTATE 'E1001' using
			message = '<span style="font-size:24px">' ||
				'Solo puedes registrar un acceso por dia' ||
				'<br><font color=#8B0000><b>Posibles Solucion:</b></font> Verificar con recursos humanos.' ||
				'</span>';
	end if;
	--==================================================================================================================
	-- Se tiene como limite 3 minutos, para hacer el siguiente registro para el mismo empleado
	--==================================================================================================================
	raise notice '%', (select (now() || ' == ' || coalesce(sale, entra))
	from nom_registro
	where id_rh_empleado = _id_rh_empleado
	order by id desc limit 1);
	
	if coalesce((select
		case when (now() - coalesce(sale, entra)) < '3 minutes'::interval then true else false end
	from nom_registro
	where id_rh_empleado = _id_rh_empleado
	order by id desc limit 1), false) then
		raise exception SQLSTATE 'E1002' using
			message = '<span style="font-size:24px">' ||
				'Ya tienes un registro' ||
				'<br><font color=#8B0000><b>Posibles Solucion:</b></font> Espera 3 minutos para hacer un registro.' ||
				'</span>';
	end if;
	--==================================================================================================================
	-- Obtenemos el horario dependiendo del dia de la semana
	--==================================================================================================================
	select
		case
			when extract(dow from _fecha) = 0 then
				jornada_domingo_inicia
			when extract(dow from _fecha) = 1 then
				jornada_lunes_inicia
			when extract(dow from _fecha) = 2 then
				jornada_martes_inicia
			when extract(dow from _fecha) = 3 then
				jornada_miercoles_inicia
			when extract(dow from _fecha) = 4 then
				jornada_jueves_inicia
			when extract(dow from _fecha) = 5 then
				jornada_viernes_inicia
			when extract(dow from _fecha) = 6 then
				jornada_sabado_inicia
		end entrada,
		case
			when extract(dow from _fecha) = 0 then
				jornada_domingo_termina
			when extract(dow from _fecha) = 1 then
				jornada_lunes_termina
			when extract(dow from _fecha) = 2 then
				jornada_martes_termina
			when extract(dow from _fecha) = 3 then
				jornada_miercoles_termina
			when extract(dow from _fecha) = 4 then
				jornada_jueves_termina
			when extract(dow from _fecha) = 5 then
				jornada_viernes_termina
			when extract(dow from _fecha) = 6 then
				jornada_sabado_termina
		end salida
	from rh_empleado_horario
	where id_rh_empleado = _id_rh_empleado
	into Registro;
	--==================================================================================================================
	if _hora between (Registro.entrada - '1 hour'::interval) and (Registro.entrada + '1 hour'::interval) then
		Informacion = Informacion || '<br/><span style="font-size: 24px">Entrada</span>';
		--==============================================================================================================
		-- Si registro anterior > 0 quiere decir que "NO" registro salida, asi que cerramos con la misma hora de entrada
		--==============================================================================================================
		if  IdAnterior > 0 then
			update nom_registro set sale = entra where id_rh_empleado = _id_rh_empleado and sale is null;
			Informacion = Informacion || '<br/><span style="font-size: 24px">No se tiene un registro de salida previo, asi que cerramos con la misma hora de entrada.</span>'
				|| '<br/>Confirma con Recursos Humanos tu situación.';
		end if;
		--==============================================================================================================
		-- Revisamos dias anteriores para identificar falta, dias festivos y descansos
		--==============================================================================================================
		if coalesce((select horario from rh_empleado where id = _id_rh_empleado), false) then
			PERFORM(select _sp_nom_faltas(_id_rh_empleado, (_fecha - '1 day'::interval)::date ));
		end if;
		--==============================================================================================================
		-- Si el registro esta dentro del limite de horario de entrada, se registra la entrada
		--==============================================================================================================
		insert into nom_registro(id_rh_empleado, entra, id_nom_turno, id_crm_proyecto)
		values(_id_rh_empleado, _fecha + _hora, 1, case when _id_crm_proyecto > 0 then _id_crm_proyecto else null end);
		Informacion = Informacion || '<br/><span style="font-size: 24px">Registro Correcto!</span>';
		NumeroMensaje = 1;
	elseif _hora between (Registro.salida - '1 hour'::interval) and (Registro.salida + '1 hour'::interval) then
		Informacion = Informacion || '<br/><span style="font-size: 24px">Salida</span>';
		--==============================================================================================================
		-- Si el registro esta dentro del limite de horario de salida, se registra la salida
		--==============================================================================================================
		if  IdAnterior > 0 then
			update nom_registro set sale = _fecha + _hora where id = IdAnterior;
			Informacion = Informacion || '<br/><span style="font-size: 24px">Registro de Salida Correcto!</span>';
			NumeroMensaje = 2;
		else
			--==========================================================================================================
			-- Revisamos dias anteriores para identificar falta, dias festivos y descansos
			--==========================================================================================================
			if coalesce((select horario from rh_empleado where id = _id_rh_empleado), false) then
				PERFORM (select _sp_nom_faltas(_id_rh_empleado, (_fecha - '1 day'::interval)::date ));
			end if;
			--==========================================================================================================
			-- Si no hay afectacion, quiere decir que no habia registro previo de entrada, se registra entrada y salida
			--==========================================================================================================
			insert into nom_registro(id_rh_empleado, entra, sale, id_nom_turno, id_crm_proyecto)
			values(_id_rh_empleado, _fecha + _hora, _fecha + _hora, 1, case when _id_crm_proyecto > 0 then _id_crm_proyecto else null end);
			Informacion = Informacion || '<br/><span style="font-size: 24px">No se tiene un registro de entrada, se registra Entrada y Salida</span>';
		end if;
	else
		Informacion = Informacion || '<br/><span style="font-size: 24px">Fuera de Horario</span>';
		--==============================================================================================================
		-- Si el registro esta fuera de los limites de entrada y salida, revisamos ingresar entrada o actualizar salida
		--==============================================================================================================
		if IdAnterior < 0 then
			--==========================================================================================================
			-- Revisamos dias anteriores para identificar falta, dias festivos y descansos
			--==========================================================================================================
			if coalesce((select horario from rh_empleado where id = _id_rh_empleado), false) then
				PERFORM(select _sp_nom_faltas(_id_rh_empleado, (_fecha - '1 day'::interval)::date ));
			end if;
			--==========================================================================================================
			-- Ingresamos la entrada
			--==========================================================================================================
			insert into nom_registro(id_rh_empleado, entra, id_nom_turno, id_crm_proyecto)
			values(_id_rh_empleado, _fecha + _hora, 1, case when _id_crm_proyecto > 0 then _id_crm_proyecto else null end);
			Informacion = Informacion || '<br/><span style="font-size: 24px">Registro de Entrada Correcto!</span>';
			NumeroMensaje = 1;
		else
			--==========================================================================================================
			-- Actualizamos con la hora de salida
			--==========================================================================================================
			update nom_registro set sale = _fecha + _hora where id = IdAnterior;
			Informacion = Informacion || '<br/><span style="font-size: 24px">Registro de Salida Correcto!</span>';
			NumeroMensaje = 2;
		end if;
	end if;
	--==================================================================================================================
	-- Verificamos posibles mensajes para el usuario
	--==================================================================================================================
	select mensaje
	from rh_empleado_mensaje
	where
		id_rh_empleado = _id_rh_empleado
		and id_doc_estatus = 1
		and fecha = _fecha
	into Mensajes;
	--==================================================================================================================
	--Por Implementar
	--_sp_nom_faltas_retardo(" + _idEmpleado + ", '" + _strFecha + "'::DATE)
	--==================================================================================================================
	-- Si todo esta bien regresamos 1.
	--==================================================================================================================
	return json_build_object(
		'numero', NumeroMensaje,
		'mensaje', coalesce(Mensajes, ''),
		'informacion', coalesce(Informacion, '')
	);
end;
$$;