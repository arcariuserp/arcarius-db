/*
funcion  para la cancelacion de movimiento financiero de cobro a cliente, la cual elimina el movimiento y
las referencias de las facturas pagadas
*/

create or replace function finanzas.movimiento_cobro_cancela(_id_rh_empleado bigint, _id bigint) returns integer
	language plpgsql
as $$
declare
begin
    --==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2023-03-26
	-- Observaciones: Se genera cancelacion de  movimiento de Cobro a cliente
	--==================================================================================================================
    -- Eliminamos los registros de los impuestos
    --==================================================================================================================
    delete from public.fin_movimiento_venta_referencia_impuesto
    where id_fin_movimiento_venta_referencia in(
        select id from public.fin_movimiento_venta_referencia where id_fin_movimiento_encabezado = _id
    );
    --==================================================================================================================
    -- Los documentos cobrados regresan a Aplicados
    --==================================================================================================================
    update public.doc_venta_encabezado set id_doc_estatus = 2 where id_doc_estatus = 5 and id in(
        select id_doc_venta_encabezado
        from public.fin_movimiento_venta_referencia where id_fin_movimiento_encabezado = _id
        );
    delete from public.fin_movimiento_venta_referencia where id_fin_movimiento_encabezado = _id;
    --==================================================================================================================
    -- Confirmamos, si tenemos cancelado una devolucion esta debera liberar el documento origen
    --==================================================================================================================
    update public.fin_movimiento_encabezado set id_doc_estatus = 15, id_fin_movimiento_encabezado = null where id = _id;
    --==================================================================================================================
	return coalesce(_id, -1);
end;
$$;