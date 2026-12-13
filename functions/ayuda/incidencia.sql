/*
incidencia que forman parte de un modulo de ayuda y que obtiene el contendio en HTML para crear la pagina de ayuda
*/

create or replace function ayuda.incidencia(_id bigint) returns jsonb
	language plpgsql
as $$
declare
	Resultado jsonb;
begin
	--==================================================================================================================
	-- Fecha: 2023-04-16
	-- Nombre: Jose Angeles
	-- Observaciones: Devolvemos incidencia para ser cargada en area de ayuda. Solo se devuelven:
	-- descripcion
	-- problema
	-- solucion
	--==================================================================================================================
	select
		row_to_json(datos)
	from (
		select
		    id,
			descripcion,
			problema,
			solucion,
			(select count(id) from public.crm_incidencia_archivo where id_crm_incidencia = crm_incidencia.id and nombre ilike '%.pdf') as pdfs
		from public.crm_incidencia
		where
			id = _id
	) as datos
	into Resultado;
	--==================================================================================================================
	return Resultado;
end;
$$;