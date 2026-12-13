/*
    funcion para obtener la informacion de propiedades del proyecto
    como son las horas hombre, cantidad de recursos utilizados, costo de horas hombre, fecha inicial y final del proyecto
*/


create or replace function prop_crm_proyecto(numeroempleado bigint, numero bigint) returns jsonb
	language plpgsql
as $$
declare
	Respuesta jsonb;
	CostoHorasHombre numeric = 0.0;
	CantidadHombre numeric = 0.0;
	TotalHoras numeric = 0.0;
	PermisoModificar boolean= false;
begin
	--==================================================================================================================
	-- Generamos informacion de propiedades del Proyecto
	PermisoModificar :=(
		select permitido 
		from rh_empleado_privilegio 
		where 
			id_rh_empleado = NumeroEmpleado
			and id_rh_privilegio = 39
	);
	--==================================================================================================================
	-- Obtenemos el costo de cantidad de horas x costo del puesto
	--==================================================================================================================
	select
		sum(nom_registro_proyecto.horas * rh_puesto.costo)
	from crm_proyecto_tarea
		inner join nom_registro_proyecto on nom_registro_proyecto.id_crm_proyecto_tarea = crm_proyecto_tarea.id
		inner join rh_empleado on rh_empleado.id = nom_registro_proyecto.id_rh_empleado
		inner join rh_puesto on rh_puesto.id = rh_empleado.id_rh_puesto
	where
		crm_proyecto_tarea.id_crm_proyecto = Numero
	into CostoHorasHombre;
	--==================================================================================================================
	-- Cantidad de recursos utilizados
	--==================================================================================================================
	select
		count(distinct nom_registro_proyecto.id_rh_empleado)
	from crm_proyecto_tarea
		inner join nom_registro_proyecto on nom_registro_proyecto.id_crm_proyecto_tarea = crm_proyecto_tarea.id
	where
		crm_proyecto_tarea.id_crm_proyecto = 64
	into CantidadHombre;
	--==================================================================================================================
	-- Cantidad total de horas de la planeacion
	--==================================================================================================================
	select
		sum(crm_proyecto_tarea.horas)
	from crm_proyecto_tarea
		inner join nom_registro_proyecto on nom_registro_proyecto.id_crm_proyecto_tarea = crm_proyecto_tarea.id
	where
		crm_proyecto_tarea.id_crm_proyecto = 64
	into TotalHoras;
	--==================================================================================================================
	select array_to_json(array_agg(row_to_json(datos)))
	from
	(
		select
			crm_proyecto.id,
			crm_proyecto.descripcion,
			count(crm_proyecto_tarea.id) conteo,
			count(crm_proyecto_tarea.fecha_inicial_base) base,
			coalesce(min(crm_proyecto_tarea.fecha_inicial::date), crm_proyecto.fecha_inicial) fecha_inicial,
			coalesce(max(crm_proyecto_tarea.fecha_final::date), crm_proyecto.fecha_final) fecha_final,
			crm_proyecto.texto,
			to_char(coalesce(CostoHorasHombre, 0), '9,999,999,999D00') as costo,
			coalesce(CantidadHombre, 0) as cantidad,
			coalesce(TotalHoras, 0) as total_horas,
			coalesce(PermisoModificar, true) permiso_modificar
		from crm_proyecto
			left join crm_proyecto_tarea on crm_proyecto_tarea.id_crm_proyecto = crm_proyecto.id
		where crm_proyecto.id = Numero
		group by
			crm_proyecto.id
	) datos
	into Respuesta ;
	--==================================================================================================================
	return Respuesta;
end;
$$;
