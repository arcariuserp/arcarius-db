/*
funcion para ingresar el movimiento o partida de ventas

ejemplo de uso:

select venta.set_producto(
    96,
    145,
    1,
    0.00,
    123.52,
    ''
);

*/

create or replace function venta.set_producto(
    _id_doc_venta_encabezado bigint, _id_inv_producto bigint, _cantidad numeric, 
    _descuento numeric, _precio numeric, _descripcion character varying
) returns bigint
	language plpgsql
as $$
declare
	_id integer;
	_CODIGO VARCHAR;
begin
    --==================================================================================================================
    -- Nombre: Jose Angeles
    -- Fecha: 2024-12-24
    -- Observaciones: Funcion que inserta un producto en la tablas de venta
    --==================================================================================================================
	_id := (select consecutivo from public.consecutivos where id = 27);
	_codigo := ( select codigo from public.inv_producto_codigo where id_inv_producto = _id_inv_producto limit 1 );
    insert into public.doc_venta_detalle(
        id,
        id_doc_venta_encabezado,
        id_inv_producto,
        cantidad,
        descuento,
        precio,
        importe,
        despachado,
        liberado,
        codigo,
        descripcion
    )
    VALUES(
        _id,
        _id_doc_venta_encabezado,
        _id_inv_producto,
        _cantidad,
        _descuento,
        _precio,
        ((_cantidad * _precio) * (1 - (_descuento/100))),
        false,
        false,
        _CODIGO,
        _descripcion
    );
    update public.consecutivos set consecutivo = _id + 1 where id = 27;
    perform (select public.sp_doc_venta_detalle_impuesto_insert(_id));
    return _id;
end;
$$;