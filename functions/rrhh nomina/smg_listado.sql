-- ==================================================================================================================
-- Nombre: smg_listado
-- Descripción: Listado de Salarios Generales
-- Autor: Jose Angeles
-- Fecha: 17-07-2021
-- ==================================================================================================================

create or replace function web.smg_listado() returns jsonb
	language plpgsql
as $$
declare
    Respuesta jsonb;
begin
    --==================================================================================================================
    -- Fecha: 17-07-2021
    -- Nombre: Jose Angeles
    -- Observaciones: Listado de Salarios Generales
    --==================================================================================================================
	select array_to_json(array_agg(row_to_json(datos)))
	from (
		select
			id,
			fecha_inicial,
			fecha_final,
			zona,
			importe as smg,
			uma_fecha,
			uma_diaria,
			uma_mensual,
			uma_anual,
			umi_fecha,
			umi
		from public.nom_smg
		order by id
	) as datos
    into Respuesta;
    --==================================================================================================================
    return Respuesta;
end;
$$;