/*
    funcion de listado de Mapas de Procesos almacenados dentro de las DB
*/


create or replace function sistema.mapaproceso_listado(_id_rh_empleado bigint, referencia character varying) returns jsonb
	language plpgsql
as $$
declare
	Respuesta jsonb;
begin
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2022-08-17
	-- Observaciones: listado de Mapas de Procesos almacenados dentro de las DB
	--==================================================================================================================
	select array_to_json(array_agg(row_to_json(datos)))
	from (
		select
			bpm_imagen.id,
			bpm_imagen.descripcion,
			bpm_imagen.version,
			coalesce(cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno, '') as cliente,
            coalesce(crm_proyecto.descripcion, '') as proyecto,
            coalesce(rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno, '') as usuario,
            to_char(bpm_imagen.fecha_registro, 'dd-MM-yyyy HH24:MI') as registro
		from public.bpm_imagen
		    inner join public.rh_empleado on rh_empleado.id = bpm_imagen.id_rh_empleado_registro
		    left join public.crm_proyecto on crm_proyecto.id = bpm_imagen.id_crm_proyecto
		    left join public.cliente on cliente.id = bpm_imagen.id_cliente
		where
		    translate(
		        bpm_imagen.descripcion
		        || coalesce(cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno, '')
		        || coalesce(crm_proyecto.descripcion, ''),
		        'áéíóúáéíóúäëïöüäëïöü','aeiouaeiouaeiouaeiou'
		    )
		    ilike translate('%' || referencia || '%','áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ','aeiouAEIOUaeiouAEIOU')
		order by
			descripcion
	) datos
	into Respuesta;
	--==================================================================================================================
	return Respuesta;
end;
$$;