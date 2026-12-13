/*
    tigger para evaluar archivo xml despues de ingresarse
*/

create trigger tr_con_gasto_detalle_archivo_inserta
	after insert
	on con_gasto_detalle_archivo
	for each row
	execute procedure _tr_con_gasto_detalle_archivo_inserta();

create function _tr_con_gasto_detalle_archivo_inserta() returns trigger
	language plpgsql
as $$
begin
	--==================================================================================================================
	-- Cuando se ingresa un archivo se procesa para extraer la información del XML
	--==================================================================================================================
	if new.nombre ilike '%.xml' then
		perform (stp_con_gasto_partida(new.id));
	end if;
	--==================================================================================================================
	-- Retornamos el dato nuevo
	--==================================================================================================================
	return new;
end;
$$;
