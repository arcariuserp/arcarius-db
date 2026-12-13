/*
    Trigger despues de actualizar el detalle del gasto
*/

create trigger _tr_con_gasto_detalle_update
	after update
	on con_gasto_detalle
	for each row
	execute procedure _tr_con_gasto_detalle_update();

create function _tr_con_gasto_detalle_update() returns trigger
	language plpgsql
as $$
DECLARE
	registro record;
BEGIN
	-- =================================================================================================================
	-- Revisamos los estatus de los detalles, si todos estan pagados el Gasto = PAGADO
	-- =================================================================================================================
	if (select count(id) from con_gasto_detalle where id_con_gasto_encabezado = new.id_con_gasto_encabezado) > 0 then
		--==========================================================================================================
		-- Si todos los detalles estan PAGADOS entonce el encabezado lo ponemos como PAGADO
		--==========================================================================================================
		if(select count(id) from con_gasto_detalle where id_doc_estatus not in(5) and id_con_gasto_encabezado = new.id_con_gasto_encabezado) = 0 then
			update con_gasto_encabezado set id_doc_estatus = 5 where id = new.id_con_gasto_encabezado;
		else
			update con_gasto_encabezado set id_doc_estatus = 2 where id_doc_estatus = 5 and id = new.id_con_gasto_encabezado;
		end if;
	end if;
    -- =================================================================================================================
	-- Si tenemos movimientos financieros por comprobar, ajustamos los importes en cada partida
	-- =================================================================================================================
	--if (select count(id) from con_gasto_fin_movimiento where id_con_gasto_encabezado = new.id_con_gasto_encabezado) > 0 then
    if false then
		for registro in
			select
				con_gasto_fin_movimiento.*,
				case when gasto > sum(fin_movimiento_encabezado.cantidad) over (ROWS UNBOUNDED PRECEDING) then
					fin_movimiento_encabezado.cantidad
				else
					gasto - (sum(fin_movimiento_encabezado.cantidad) over (ROWS UNBOUNDED PRECEDING) - fin_movimiento_encabezado.cantidad)
				end saldo
			from con_gasto_fin_movimiento
				inner join fin_movimiento_encabezado on fin_movimiento_encabezado.id = con_gasto_fin_movimiento.id_fin_movimiento_encabezado,
				sp_con_gasto_encabezado_total_select(fin_movimiento_encabezado.id) gasto
			where
                con_gasto_fin_movimiento.id_fin_movimiento_encabezado in(select tempo.id_fin_movimiento_encabezado from con_gasto_fin_movimiento tempo where id_con_gasto_encabezado = 299)
            order by con_gasto_fin_movimiento.id
		loop
			update con_gasto_fin_movimiento set importe = registro.saldo where id = registro.id;
		end loop;
	end if;

	RETURN NEW;
END;
$$;