/*
Seguimiento web: ejecutar despues de las cuatro funciones de seguimiento desktop.
No modifica esas firmas ni ejecuta movimientos de inventario o pagos.
Los importes pagados corresponden a referencias de movimientos aplicados (estatus 19),
no al importe solicitado en una SPP.
*/

begin;

do $preflight$
begin
    if to_regprocedure('public.stp_compra_listado_seguimiento(bigint,character varying,boolean)') is null
        or to_regprocedure('public.stp_compra_listado_seguimiento_detalle(bigint,bigint)') is null
        or to_regprocedure('compra.get_seguimiento_compra_solicitud_v11(bigint,bigint)') is null
        or to_regprocedure('compra.get_seguimiento_compra_producto_v11(bigint,character varying,boolean,refcursor)') is null then
        raise exception 'Instale primero las cuatro funciones de seguimiento desktop.';
    end if;
    -- Estas columnas se usan en compra.get_proveedor_comercial; validar en cada cliente.
    if exists (
        select 1
        from (values
            ('fin_movimiento_compra_referencia', 'importe'),
            ('fin_movimiento_compra_referencia', 'id_doc_compra_encabezado'),
            ('fin_movimiento_compra_referencia', 'id_fin_movimiento_encabezado'),
            ('fin_movimiento_encabezado', 'id'),
            ('fin_movimiento_encabezado', 'id_doc_estatus')
        ) as requeridas(tabla, columna)
        where not exists (
            select 1 from information_schema.columns c
            where c.table_schema = 'public' and c.table_name = requeridas.tabla
                and c.column_name = requeridas.columna
        )
    ) then
        raise exception 'Verifique las columnas de referencias financieras en la base del cliente.';
    end if;
end;
$preflight$;

create or replace function compra.get_seguimiento_compra_documentos_web(
    p_id_rh_empleado bigint, p_referencia varchar, p_historico boolean
) returns jsonb
language sql
as $$
    select coalesce(jsonb_agg(to_jsonb(datos) order by datos.fecha, datos.folios), '[]'::jsonb)
    from (
        -- Una orden puede aparecer varias veces por sus SPP o referencias financieras.
        select distinct
            d.id, h.id_doc_tipo,
            d."Proveedor" as proveedor, d."Empleado" as empleado,
            d."Fecha" as fecha, d."Fecha Entrega" as fecha_entrega, d."Dias" as dias,
            d."Folio [F]" as folios, d."Proyecto [P]" as proyecto,
            d."Centro Costo [CC]" as centro_costo, d."Referencia [R]" as referencia,
            d."Estatus" as estatus, d."Moneda" as moneda, d."Total" as total,
            d."Comentario [C]" as comentario
        from public.stp_compra_listado_seguimiento(p_id_rh_empleado, p_referencia, p_historico) d
        inner join public.doc_compra_encabezado h on h.id = d.id
    ) datos;
$$;

create or replace function compra.get_seguimiento_compra_detalle_web(
    p_id_rh_empleado bigint, p_id bigint, p_historico boolean
) returns jsonb
language plpgsql
as $$
declare
    v_partidas jsonb;
    v_solicitudes jsonb;
    v_pago_orden numeric;
begin
    -- Las consultas desktop de detalle no validan por si mismas la visibilidad de la orden.
    if not exists (
        select 1
        from public.stp_compra_listado_seguimiento(p_id_rh_empleado, '', p_historico) d
        where d.id = p_id
    ) then
        raise exception 'El documento no esta disponible para seguimiento.';
    end if;

    select coalesce(jsonb_agg(to_jsonb(d)), '[]'::jsonb)
    into v_partidas
    from public.stp_compra_listado_seguimiento_detalle(p_id_rh_empleado, p_id) d;

    select coalesce(jsonb_agg(to_jsonb(s) order by s.fecha, s.id), '[]'::jsonb)
    into v_solicitudes
    from (
        select distinct solicitud.*,
            coalesce((
                select sum(r.importe)
                from public.fin_movimiento_compra_referencia r
                inner join public.fin_movimiento_encabezado m
                    on m.id = r.id_fin_movimiento_encabezado and m.id_doc_estatus = 19
                where r.id_doc_compra_encabezado = solicitud.id
            ), 0) as importe_pagado
        from compra.get_seguimiento_compra_solicitud_v11(p_id_rh_empleado, p_id) solicitud
    ) s;

    select coalesce(sum(r.importe), 0)
    into v_pago_orden
    from public.fin_movimiento_compra_referencia r
    inner join public.fin_movimiento_encabezado m
        on m.id = r.id_fin_movimiento_encabezado and m.id_doc_estatus = 19
    where r.id_doc_compra_encabezado = p_id;

    -- No se suman pagos directos con pagos de SPP: son conceptos distintos.
    return jsonb_build_object('partidas', v_partidas, 'solicitudes', v_solicitudes,
        'pago_orden', v_pago_orden);
end;
$$;

-- Corrige el conteo de entregas sin sustituir atributos personalizados del cliente.
-- Antes se validaba la orden origen, y una recepcion cancelada podia reducir el faltante.
do $cursor_fix$
declare
    v_definicion text;
begin
    select pg_get_functiondef(
        'compra.get_seguimiento_compra_producto_v11(bigint,character varying,boolean,refcursor)'::regprocedure)
    into v_definicion;
    if position('dce.id_doc_estatus not in(1,3,29)' in v_definicion) > 0 then
        null; -- Ya contiene la correccion.
    elsif position('doc_compra_encabezado.id_doc_estatus not in(1,3,29)' in v_definicion) > 0 then
        execute replace(v_definicion,
            'doc_compra_encabezado.id_doc_estatus not in(1,3,29)',
            'dce.id_doc_estatus not in(1,3,29)');
    else
        raise exception 'Cursor de productos personalizado: revise el filtro de recepciones antes de migrar.';
    end if;
end;
$cursor_fix$;

create or replace function compra.get_seguimiento_compra_productos_web(
    p_id_rh_empleado bigint, p_referencia varchar, p_historico boolean
) returns jsonb
language plpgsql
as $$
declare
    v_cursor refcursor;
    v_registro record;
    v_fila jsonb;
    v_datos jsonb := '[]'::jsonb;
    v_columnas jsonb := '[]'::jsonb;
    v_ordenes bigint[];
    v_id bigint;
begin
    -- Conserva el mismo alcance por empleado/departamento que la pestana Documentos.
    select coalesce(array_agg(distinct d.id), array[]::bigint[])
    into v_ordenes
    from public.stp_compra_listado_seguimiento(p_id_rh_empleado, '', p_historico) d;

    v_cursor := compra.get_seguimiento_compra_producto_v11(
        p_id_rh_empleado, p_referencia, p_historico, 'seguimiento_web_productos');
    loop
        fetch v_cursor into v_registro;
        exit when not found;
        v_fila := to_jsonb(v_registro);
        v_id := (v_fila ->> 'IdDocCompra')::bigint;
        if v_id = any(v_ordenes) then
            -- El cursor incluye renglones de conceptos, que se conservan para consulta.
            v_datos := v_datos || jsonb_build_array(v_fila);
            if v_columnas = '[]'::jsonb then
                select coalesce(jsonb_agg(llave order by llave), '[]'::jsonb)
                into v_columnas from jsonb_object_keys(v_fila) as campos(llave);
            end if;
        end if;
    end loop;
    close v_cursor;
    return jsonb_build_object('datos', v_datos, 'columnas', v_columnas);
end;
$$;

commit;
