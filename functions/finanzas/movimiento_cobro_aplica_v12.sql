/*
funcion para la creacion de movimiento financiero de cobro a cliente, la cual genera el movimiento y 
las referencias de las facturas pagadas
*/

create or replace function finanzas.movimiento_cobro_aplica_v12(
    _id_rh_empleado bigint, _id_fin_banco bigint, _id_cliente bigint, _id_doc_cobro bigint,
    _id_fin_transaccion_tipo bigint, _id_fin_proposito bigint, _id_fin_banco_catalogo bigint, _fecha date,
    _descripcion character varying, _referencia character varying, _cuenta_destino character varying,
    _cantidad numeric, _tc numeric
) returns integer
	language plpgsql
as $$
declare
	_id bigint;
	_folio integer;
	MonedaLocal bigint;
	MonedaCantidad bigint;
	MonedaBanco bigint;
begin
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2023-03-26
	-- Observaciones: Se genera movimiento de Cobro a cliente
	--==================================================================================================================
    MonedaLocal :=(select valor from public.cfg_documento where id = 289);
    --==================================================================================================================
    -- Varificamos que tengamos el tipo de cambio cuando las monedas sean diferentes a la Local
    --==================================================================================================================
    if MonedaLocal != (select id_fin_moneda from public.fin_banco where id = _id_fin_banco) then
        if( _tc = 0.0) then
            raise exception SQLSTATE 'E0002' using
                message = '<span style="font-size:14px">' ||
                    'Estas utilizando Bancos con Moneda Extranjera, y necesito un Tipo de Cambio' ||
                    '<br><font color=#8B0000><b>Posibles solucion:</b></font> Deberas capturar un Tipo de Cambio.' ||
                    '</span>';
            return false;
        end if;
    end if;
    --==================================================================================================================
    -- Verificamos las monedas del movimiento
    --==================================================================================================================
        select
            into MonedaCantidad, MonedaBanco
            count(distinct doc_venta_encabezado.id_fin_moneda),
            sum(case when doc_venta_encabezado.id_fin_moneda != banco.id_fin_moneda then
                1
            else
                0
            end)
        from public.doc_venta_encabezado
            inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
            inner join public.fin_venta_agrupar on fin_venta_agrupar.id_doc_venta_encabezado = doc_venta_encabezado.id,
            (select id_fin_moneda from public.fin_banco where id = _id_fin_banco) banco
        where
            fin_venta_agrupar.id_rh_empleado = _id_rh_empleado
            and cliente.id = _id_cliente;
    if (MonedaCantidad > 1) then
        raise exception SQLSTATE 'E0002' using
            message = '<span style="font-size:14px">' ||
                'Estas utilizando documentos con diferentes Monedas' ||
                '<br><font color=#8B0000><b>Posibles solucion:</b></font> Solo selecciona documentos con la misma moneda.' ||
                '</span>';
        return false;
    end if;
    --==================================================================================================================
    -- Estructura principal de la funcion
    --==================================================================================================================
    _id = (select consecutivo from public.consecutivos where id = 41);
    _folio = (select folio from public.doc_tipo where id = 1026);
    insert into public.fin_movimiento_encabezado(
        id,
        fecha,
        descripcion,
        folio,
        cantidad,
        id_fin_banco,
        referencia,
        cuenta_destino,
        id_cliente,
        id_doc_tipo,
        id_doc_cobro,
        id_doc_estatus,
        tc,
        id_fin_transaccion_tipo,
        id_fin_proposito,
        id_fin_banco_catalogo
    )
    VALUES(
        _id,
        _fecha,
        _descripcion,
        _folio,
        _cantidad,
        _id_fin_banco,
        _referencia,
        _cuenta_destino,
        _id_cliente,
        1026,
        _id_doc_cobro,
        19,
        _tc,
        _id_fin_transaccion_tipo,
        _id_fin_proposito,
        _id_fin_banco_catalogo
    );
    --==================================================================================================
    -- Creamos las referencias de las facturas pagadas
    --==================================================================================================
    insert into public.fin_movimiento_venta_referencia
        select
            _id,
            doc_venta_encabezado.id,
            fin_venta_agrupar.importe
        from public.doc_venta_encabezado
            inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
            inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
            inner join public.fin_venta_agrupar on fin_venta_agrupar.id_doc_venta_encabezado = doc_venta_encabezado.id
        where
            fin_venta_agrupar.id_rh_empleado = _id_rh_empleado
            and cliente.id = _id_cliente;
    --==================================================================================================
    -- Jose Angeles
    -- Fecha: 2020-10-13
    -- Creamos los registros de doc_relacion, los cuales son utiles para generar el flujo de documentos
    --==================================================================================================
    insert into public.doc_relacion(id_fin_movimiento_encabezado_destino, id_doc_venta_encabezado_origen)
        select
            _id,
            doc_venta_encabezado.id
        from public.doc_venta_encabezado
            inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
            inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
            inner join public.fin_venta_agrupar on fin_venta_agrupar.id_doc_venta_encabezado = doc_venta_encabezado.id
        where
            fin_venta_agrupar.id_rh_empleado = _id_rh_empleado
            and cliente.id = _id_cliente
        group by
            doc_venta_encabezado.id;
    --==================================================================================================
    -- Insertamos los impuestos afectados
    --==================================================================================================
    insert into public.fin_movimiento_venta_referencia_impuesto(id_fin_movimiento_venta_referencia, id_doc_impuesto, importe)
        select
            fin_movimiento_venta_referencia.id,
            impuesto.id_doc_impuesto,
            round(sum((impuesto.importe) * (fin_movimiento_venta_referencia.importe / public.sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id) )), 2)
        from public.doc_venta_encabezado
            inner join (
                select
                    doc_venta_detalle.id_doc_venta_encabezado,
                    doc_venta_detalle_impuesto.id_doc_impuesto,
                    sum(doc_venta_detalle_impuesto.importe - doc_venta_detalle_impuesto.descuento_general) importe
                from public.doc_venta_detalle_impuesto
                    inner join public.doc_venta_detalle on
                        doc_venta_detalle.id = doc_venta_detalle_impuesto.id_doc_venta_detalle
                group by
                    doc_venta_detalle.id_doc_venta_encabezado,
                    doc_venta_detalle_impuesto.id_doc_impuesto
            ) impuesto on impuesto.id_doc_venta_encabezado = doc_venta_encabezado.id
            inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
            inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
            inner join public.fin_movimiento_venta_referencia on fin_movimiento_venta_referencia.id_doc_venta_encabezado = doc_venta_encabezado.id
        where
            fin_movimiento_venta_referencia.id_fin_movimiento_encabezado = _ID
        group by
            fin_movimiento_venta_referencia.id,
            doc_venta_encabezado.id,
            impuesto.id_doc_impuesto;
    --==================================================================================================
    -- Cambiamos los estatus de las facturas pagadas insertando el estatus
    --==================================================================================================
    insert into public.doc_venta_estatus(id_doc_venta_encabezado, id_doc_estatus, id_rh_empleado, fecha)
    select
        doc_venta_encabezado.id,
        5,
        _id_rh_empleado,
        now()
    from public.doc_venta_encabezado
        inner join public.doc_venta_detalle on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
        left join (
            select
                doc_venta_detalle_impuesto.id_doc_venta_detalle,
                sum(
                case when doc_impuesto.retencion then
                    doc_venta_detalle_impuesto.importe * -1
                else
                    doc_venta_detalle_impuesto.importe
                end) as importe
            from public.doc_venta_detalle_impuesto
                inner join public.doc_impuesto on doc_impuesto.id = doc_venta_detalle_impuesto.id_doc_impuesto
            group by doc_venta_detalle_impuesto.id_doc_venta_detalle
        ) as doc_venta_detalle_impuesto on doc_venta_detalle_impuesto.id_doc_venta_detalle = doc_venta_detalle.id
        inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
    where
        cliente.id = _id_cliente
        and doc_venta_encabezado.id in(select id_doc_venta_encabezado from public.fin_venta_agrupar where id_rh_empleado = _id_rh_empleado)
    group by
        doc_venta_encabezado.id
    having
        (
            (select round(sum(abs(fin_movimiento_venta_referencia.importe)), 2) from public.fin_movimiento_venta_referencia where id_doc_venta_encabezado = doc_venta_encabezado.id)
            - public.sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id)
        ) between -1.00 and 1.00;
    --==================================================================================================
    -- Borramos las referencias de las facturas
    --==================================================================================================
    delete from public.fin_venta_agrupar
    where id_rh_empleado = _id_rh_empleado
    and id_doc_venta_encabezado in(
        select
            doc_venta_encabezado.id
        from public.doc_venta_encabezado
            inner join public.cliente on cliente.id = doc_venta_encabezado.id_cliente
            inner join public.doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
            inner join public.fin_venta_agrupar on fin_venta_agrupar.id_doc_venta_encabezado = doc_venta_encabezado.id
        where
            fin_venta_agrupar.id_rh_empleado = _id_rh_empleado
            and cliente.id = _id_cliente
        );
    --==================================================================================================================
    --Actualizamos consecutivo y folio
    --==================================================================================================================
    update public.doc_tipo set folio = _folio + 1 where id = 1026;
    update public.consecutivos set consecutivo = consecutivo + 1 where id = 41;
	--==================================================================================================================
	return coalesce(_id, -1);
end;
$$;