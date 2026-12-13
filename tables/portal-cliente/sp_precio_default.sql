/*
funcion para obtener el precio default de un producto, se le pasa el id del producto 
y retorna el precio con impuestos incluidos
*/

create or replace function sp_precio_default(numero bigint) returns numeric
	language plpgsql
as $$
declare
	Precio numeric;
	Impuesto numeric;
begin
	--==================================================================================================================
	-- Calculamos el precio del producto, con los impuestos configurados y precio de lista default
	--==================================================================================================================
	select
		inv_precio_producto.precio
	from inv_precio_producto
	where
		inv_precio_producto.id_inv_precio = (select valor from cfg_documento where id = 3)
		and inv_precio_producto.id_inv_producto = Numero
	into Precio;
	--==================================================================================================================
	-- Determinamos el impuestos del producto
	--==================================================================================================================
	select
		sum(
		    inv_precio_producto.precio * (doc_impuesto.tasa / 100.0) * case when doc_impuesto.retencion then -1 else 1 end
		)
	from inv_precio_producto
		inner join inv_impuesto_venta on inv_impuesto_venta.id_inv_producto = inv_precio_producto.id_inv_producto
		inner join doc_impuesto on doc_impuesto.id = inv_impuesto_venta.id_doc_impuesto
	where
		inv_precio_producto.id_inv_precio = (select valor from cfg_documento where id = 3)
		and inv_precio_producto.id_inv_producto = Numero
	into Impuesto;
	--==================================================================================================================
	-- Retornamos el precio total
	--==================================================================================================================
	return round(coalesce(Precio, 0) + coalesce(Impuesto, 0), 2);
end;
$$;