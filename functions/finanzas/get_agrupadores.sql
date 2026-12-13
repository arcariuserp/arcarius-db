/*
funcion para obtener listado de agrupadores financieros
*/

create or replace function finanzas.get_agrupadores(_id_rh_empleado bigint) returns jsonb
	language plpgsql
as $$
declare
	Resultado jsonb;
begin
	--==================================================================================================================
	-- Fecha: 2026-11-16
	-- Nombre: Jose Angeles
	-- Observaciones: Generamos la función para cargar el listado de agrupadores financieros.
	--==================================================================================================================
	select
		array_to_json(array_agg(row_to_json(datos)))
	from (
        select
            id, descripcion, orden, ingreso
        from public.fin_agrupador
        order by
            descripcion
	) as datos
	into Resultado;
	--==================================================================================================================
	return coalesce(Resultado, '[]');
end;
$$;