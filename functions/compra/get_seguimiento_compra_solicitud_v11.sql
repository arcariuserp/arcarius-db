create function compra.get_seguimiento_compra_solicitud_v11(p_id_rh_empleado bigint, p_id bigint) returns TABLE(id bigint, folio character varying, fecha date, importe numeric, moneda character varying, estatus character varying)
	language plpgsql
as $$
declare
    NumeroNuevo bigint;
begin
	--==================================================================================================================
	-- Nomnbre: Jose Angeles
	-- Fecha: 2026-03-05
	-- Observaciones: Listado de solicitudes pago a proveedores a partir del ID de orden de compra para mostrar
	-- informacion dentro de la ventana de seguimiento de compras
	--==================================================================================================================
    return query
    select
        doc_compra_encabezado.id,
        (doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0'))::varchar as folio,
        doc_compra_encabezado.fecha::date as fecha,
        sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id) as importe,
        fin_moneda.simbolo2 as moneda,
        (doc_estatus.descripcion || '|' || doc_estatus.color || '|' || public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')))::varchar as estatus
    from doc_compra_encabezado
        inner join doc_tipo
            on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
            and doc_tipo.id = 1111	-- Solicitud Pago Proveedor
        inner join fin_moneda on fin_moneda.id = doc_compra_encabezado.id_fin_moneda
        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
        inner join doc_relacion
            on doc_relacion.id_doc_compra_encabezado_destino = doc_compra_encabezado.id
            and doc_relacion.id_doc_compra_encabezado_origen = p_id
    order by
        fecha;
end;
$$;