/*
    tigger solo para vlalidar moneda y tipo de operación para confir que el proveedor acepte operaciones de gasto
*/


create trigger tr_con_gasto_detalle_valida
	before insert or update
	on con_gasto_detalle
	for each row
	execute procedure _tr_con_gasto_detalle_valida();


create function _tr_con_gasto_detalle_valida() returns trigger
	language plpgsql
as $$
DECLARE
	NumeroOperacion integer := -1;
BEGIN
	NumeroOperacion :=(select compragasto from proveedor where id = new.id_proveedor);
	--==================================================================================================================
	-- Confirmamos las reglas del documento de gasto antes de agregar o ajustar
	--==================================================================================================================
	if (TG_OP = 'INSERT') then
		--==============================================================================================================
		-- Validamos que el proveedor acepte operaciones de compra
		-- 1 = Ambos, 2 = Compra, 3 = Gasto
		--==============================================================================================================
        if(NumeroOperacion = 2) then
			raise exception SQLSTATE 'AR001' using
				message = '<span style="font-size:14px">' ||
					'El proveedor no esta configurado para Gastos' ||
					'<br><font color=#8B0000><b>Posible Solucion:</b></font> Deberas capturar el movimiento en Compras.' ||
					'</span>';
			return false;
		end if;
		--==============================================================================================================
		-- Aseguramos que el detalle tenga la misma moneda que el encabezado
		--==============================================================================================================
		new.id_fin_moneda = (select id_fin_moneda from con_gasto_encabezado where id = new.id_con_gasto_encabezado);
		--==============================================================================================================
        return new;
    elsif (TG_OP = 'UPDATE') then
	    --==============================================================================================================
		-- Validamos que el proveedor acepte operaciones de compra
		-- 1 = Ambos, 2 = Compra, 3 = Gasto
		--==============================================================================================================
        if(NumeroOperacion = 2) then
			raise exception SQLSTATE 'AR001' using
				message = '<span style="font-size:14px">' ||
					'El proveedor no esta configurado para Gastos' ||
					'<br><font color=#8B0000><b>Posible Solucion:</b></font> Deberas capturar el movimiento en Compras.' ||
					'</span>';
			return false;
		end if;
		--==============================================================================================================
		-- Aseguramos que el detalle tenga la misma moneda que el encabezado
		--==============================================================================================================
		new.id_fin_moneda = (select id_fin_moneda from con_gasto_encabezado where id = new.id_con_gasto_encabezado);
		--==============================================================================================================
        return new;
    end if;
	--==================================================================================================================
	return new;
END;
$$;