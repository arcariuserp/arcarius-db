/*
listado de incidencias que forman parte de un modulo de ayuda
*/

create or replace function ayuda.listado(_id bigint) returns jsonb
	language plpgsql
as $$
declare
	Resultado jsonb;
begin
	--==================================================================================================================
	-- Fecha: 2023-04-16
	-- Nombre: Jose Angeles
	-- Observaciones: Devolvemos listado de incidencias, que son cada item de ayuda dentro del modulo
	-- Esta tabla crm_incidencia_clasifica hace referencia a los ID para mostrar listado de ayudas
	--==================================================================================================================
	select
		json_agg(row_to_json(datos))
	from (
		select
		    crm_incidencia.id,
			crm_incidencia.descripcion
		from public.crm_incidencia
		    inner join public.crm_incidencia_clasifica
		        on crm_incidencia_clasifica.id = crm_incidencia.id_crm_incidencia_clasifica
		        and crm_incidencia_clasifica.id = _id
		order by
		    crm_incidencia.descripcion
	) as datos
	into Resultado;
	--==================================================================================================================
	return Resultado;
end;
$$;