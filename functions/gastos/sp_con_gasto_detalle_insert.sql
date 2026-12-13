/*
    funcion para ingresar detalle o comprobantes de gasto
*/

create or replace function sp_con_gasto_detalle_insert(_concepto character varying, _referencia character varying, _importe numeric, _id_con_gastos_catalogo bigint, _id_con_gasto_encabezado bigint, _fecha date, _id_proveedor bigint, _baseimpuesto numeric) returns bigint
	language plpgsql
as $$
declare
	Numero bigint;
	NumeroGasto bigint;
begin
	--==================================================================================================================
	-- OBTENEMOS VALORES
	--==================================================================================================================
	Numero := (select consecutivo from consecutivos where id = 53 );
	NumeroGasto := (select id from con_gasto_catalogo where id = _id_con_gastos_catalogo );
	insert into con_gasto_detalle(
		id,
		concepto,
		referencia,
		importe,
		id_con_gasto_catalogo,
		id_con_gasto_encabezado,
		fecha,
		id_proveedor,
		baseimpuesto
	)
	values(
		Numero,
		_concepto,
		_referencia,
		trunc(_importe, 2),
		NumeroGasto,
		_id_con_gasto_encabezado,
		_fecha,
		_id_proveedor,
		_baseimpuesto
	);
	--==================================================================================================================
	-- SI SE INSERTO EL GASTO, ACTUALIZAMOS CONSECUTIVO Y
	-- INSERTAMOS LOS IMPUESTOS CORRESPONDIENTES AL GASTO
	--==================================================================================================================
        if found then
            update consecutivos set consecutivo = Numero + 1 where id = 53;
        end if;
	--==================================================================================================================
	return Numero;
end;
$$;