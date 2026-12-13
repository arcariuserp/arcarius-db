/*
funcion para crear un documento de venta, se le pasan los parametros necesarios para crear 
el encabezado y la informacion extra del documento de venta

Ejemplo de uso:
select venta.encabezado_insert(
    1103,       --Pedido Venta Web
    1,              -- Cliente del portal
    null,
    1,      -- Domicilio del cliente del portal
    '2026-11-01',       -- fecha actual
    0,
    '',
    '',
    '',
    1,          -- es necesario tener una empleado (por default 1)
    null,
    null,
    null,
    101,        -- moneda en que vendemos (101 = MXN, 147 = USD)
    null,
    1.00            -- cuando es MXN = 1.00 en caso contrario determinamos el TC del USD
);

Funcion para determinar el tipo de cambio del dia, se le pasa el id de la moneda y la fecha.
select sp_precio_tipo_cambio(147, current_date);
*/

create or replace function venta.encabezado_insert(
    _id_doc_tipo bigint, _id_cliente bigint, _id_cliente_contacto bigint, _id_cliente_domicilio bigint,
    _fecha date, _dias bigint, _observaciones character varying, _referencia character varying,
    _ordencompra character varying, _id_rh_empleado bigint, _id_doc_cobro bigint, _id_sat_usocfdi bigint,
    _id_doc_venta_metodopago bigint, _id_fin_moneda bigint, _id_crm_proyecto bigint, _tc_general numeric
    ) returns bigint
	language plpgsql
as $$
declare
	_id bigint;
	_id_extra bigint;
begin
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2023-03-28
	-- Observaciones: Creamos el encabezado del documento de venta
	--==================================================================================================================
	_id := (select consecutivo from public.consecutivos where id = 26);
    insert into public.doc_venta_encabezado(
        id,
        id_cliente,
        id_cliente_contacto,
        id_doc_tipo,
        fecha,
        dias,
        observaciones,
        referencia,
        ordencompra,
        id_rh_empleado,
        id_doc_estatus,
	    id_cliente_domicilio,
	    id_doc_cobro,
	    id_fin_moneda,
	    id_crm_proyecto,
	    tc_general
    )
    values(
        _id,
        _id_cliente,
        _id_cliente_contacto,
        _id_doc_tipo,
        _fecha + CURRENT_TIME - '1 hour'::interval,
        _dias,
        _observaciones,
        _referencia,
        _ordencompra,
        _id_rh_empleado,
        1,
	    _id_cliente_domicilio,
	    _id_doc_cobro,
	    _id_fin_moneda,
	    _id_crm_proyecto,
	    _tc_general
    );
    --==================================================================================================================
    -- Generamos la información extra del documento de venta
    --==================================================================================================================
    insert into public.doc_venta_encabezado_extra(id_doc_venta_encabezado, id_sat_usocfdi, id_doc_venta_metodopago)
    values(_id, _id_sat_usocfdi, _id_doc_venta_metodopago);
    --==================================================================================================================
    -- Ajustamos el consecutivo
    --==================================================================================================================
	update public.consecutivos set consecutivo = _id + 1 where id = 26;
	--==================================================================================================================
	return _id;
end;
$$;