/*
Devuelve el total del encabezado de venta
*/

create function sp_doc_venta_encabezado_total_select(_id_doc_venta_encabezado bigint) returns numeric
	language plpgsql
as $$
declare
	_total numeric := 0.00;
begin
	--=============================================================================================
	_total := (
		SELECT round(sp_doc_venta_encabezado_select_subtotal(_id_doc_venta_encabezado),2)
		+ round(sp_doc_venta_detalle_impuesto_select(_id_doc_venta_encabezado),2)
	);
	--=============================================================================================
	return coalesce(_total, 0.00);
end;
$$;