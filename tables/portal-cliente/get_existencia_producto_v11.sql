/*
funcion para ontener la existencia de un producto en un almacen especifico, 
se le pasa el id del producto y el id del almacen
*/

create or replace function inventario.get_existencia_producto_v11(p_id_inv_producto bigint, p_id_inv_almacen bigint) returns numeric
	language plpgsql
as $$
DECLARE
    v_respuesta numeric = 0;
BEGIN
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2026-03-30
	-- Observaciones: Obtenemos la disponibilidad con respecto a la existencias de un producto
	-- La existencia - pedidos - prestamos
	--==================================================================================================================
	select
		sum(trunc(inv_stock.existencia - coalesce(inv_stock.pedido, 0) - coalesce(prestamos.cantidad, 0) - coalesce(inv_stock.preparado, 0) + coalesce(inv_stock.consignacion, 0), 4)) as disponible
	from public.inv_stock
		inner join public.inv_almacen on inv_almacen.id = inv_stock.id_inv_almacen
		left join lateral(
		    select
		        sum(inv_prestamo_detalle.cantidad) - coalesce(sum(inv_prestamo_devolucion.cantidad), 0) as cantidad
		    from public.inv_prestamo_detalle
		        left join public.inv_prestamo_devolucion on inv_prestamo_devolucion.id_inv_prestamo_detalle = inv_prestamo_detalle.id
		    where
		        inv_prestamo_detalle.id_inv_producto = p_id_inv_producto
		) as prestamos on true
	where
	    inv_stock.id_inv_producto = p_id_inv_producto
		and inv_almacen.id = p_id_inv_almacen
	into v_respuesta;
	--==================================================================================================================
	-- devolvemos la respuesta de la cantidad diiponible
	--==================================================================================================================
	return coalesce(v_respuesta, 0);
END;
$$;