/*
    funcion para ingresar impuestos con base en el detalle de gasto
*/

create function sp_con_gasto_detalle_impuesto_insert(_id bigint, _importe numeric, _id_doc_impuesto bigint) returns bigint
	language plpgsql
as $$
declare
	_impuesto numeric;
begin
	--==================================================================================================================
	-- Generamos el registro de los impuestos relacionados con el concepto del Gasto
	--==================================================================================================================
	select 
		into _impuesto
		(_importe * ( coalesce(tasa, 0)/100 ))
	from doc_impuesto
	where 
		id = _id_doc_impuesto;
	insert into con_gasto_detalle_impuesto(id_doc_impuesto, id_con_gasto_detalle, importe, base)
	values( _id_doc_impuesto, _id, _impuesto, _importe );
	--==================================================================================================================
	-- Si todo sale bien regresamos el id nuevo
	--==================================================================================================================
	if found then
		return _id;
	else
		return -1;
	end if;
end;
$$;