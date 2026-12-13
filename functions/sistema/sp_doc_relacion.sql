/**
* Function: sp_doc_relacion
* Description: Generamos la informacion en formato XML para mostrar el diagrama de flujo del documento don respecto a otros documentos
* relacionados como ventas, compras, finanzas, gastos y mantenimientos
*/
create function sp_doc_relacion(numeroventa bigint, numerocompra bigint, numerofinanza bigint, numerogasto bigint, numeromtto bigint) returns xml
	language plpgsql
as $$
declare
	Fondo bigint[];
	Respuesta xml;
	Respuesta2 varchar[];
	forRegistro record;
begin
	--==================================================================================================================
	-- Generamos la informacion en formato XML para mostrar el diagrama de flujo del documento del parametro
	-- Cuando se agrupan documentos desde ventana de ventas, obtenemos varios documentos que generan un solo documento
	--==================================================================================================================
	if coalesce(numeroventa, -1) > 0 then
	    if (select count(id_doc_venta_encabezado_origen) from doc_relacion where id_doc_venta_encabezado_destino = numeroventa) > 0 then
            for forRegistro in
                select id_doc_venta_encabezado_origen from doc_relacion where id_doc_venta_encabezado_destino = NumeroVenta
            loop
                Fondo := (select sp_doc_relacion_fondo(forRegistro.id_doc_venta_encabezado_origen, NumeroCompra, NumeroFinanza, NumeroGasto, NumeroMtto));
                if Fondo is null then
                    Fondo := (select array[forRegistro.id_doc_venta_encabezado_origen, numerocompra, numerofinanza, numerogasto, numeromtto]);
                end if;
                Respuesta2 := array_cat(
                    Respuesta2,
                    sp_doc_relacion_diagrama(Fondo[1], Fondo[2], Fondo[3], Fondo[4], Fondo[5])
                );
            end loop;
        else
            Fondo := (select sp_doc_relacion_fondo(numeroventa, NumeroCompra, NumeroFinanza, NumeroGasto, NumeroMtto));
            if Fondo is null then
                Fondo := (select array[numeroventa, numerocompra, numerofinanza, numerogasto, numeromtto]);
            end if;
            Respuesta2 := array_cat(
                Respuesta2,
                sp_doc_relacion_diagrama(Fondo[1], Fondo[2], Fondo[3], Fondo[4], Fondo[5])
            );
        end if;
        select
            xmlelement(
                name "mxGraphModel",
                xmlelement(
                    name "root",
                    xmlelement(
                        name "mxCell",
                        xmlattributes(
                            0 as "id"
                        )
                    ),
                    xmlelement(
                        name "mxCell",
                        xmlattributes(
                            1 as "id",
                            0 as "parent"
                        )
                    ),
                    xmlagg(xml)
                )
            )
        from (
            with datos as (
                select distinct unnest(Respuesta2) as registro
            )
            select
                distinct on (d1)
                xmlelement(
                        name "mxCell",
                        xmlattributes(
                            d1 as "id",
                            case
                                when substring(d1, 1, 1) = 'V' then
                                    (select
                                        '<html>' || doc_tipo.prefijo || lpad(coalesce(doc_venta_encabezado.folio, 0)::varchar, 7, '0')
                                        ||  '<br/>' || doc_estatus.descripcion
                                        ||  '<br/>' || (cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_venta_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
                                        inner join cliente on cliente.id = doc_venta_encabezado.id_cliente
                                        inner join doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
                                    where doc_venta_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'C' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>C:' || doc_estatus.descripcion
                                        ||  '<br/>' || (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_compra_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                                        inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                                    where doc_compra_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'R' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>R:' || doc_estatus.descripcion
                                        ||  '<br/>' || (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_compra_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                                        inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                                    where doc_compra_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'P' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>P:' || doc_estatus.descripcion
                                        ||  '<br/>' || (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_compra_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                                        inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                                    where doc_compra_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'F' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(fin_movimiento_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>' || doc_estatus.descripcion
                                        ||  '<br/>' || case
                                            when fin_movimiento_encabezado.id_proveedor is not null then
                                                (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                            when fin_movimiento_encabezado.id_cliente is not null then
                                                (cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno)
                                            when fin_movimiento_encabezado.id_rh_empleado is not null then
                                                (rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno)
                                            when fin_movimiento_encabezado.id_fin_concepto is not null then
                                                fin_concepto.descripcion
                                        end
                                        ||  '<br/>' || to_char(fin_movimiento_encabezado.cantidad, '9,999,990D00')
                                        || '</html>'
                                    from fin_movimiento_encabezado
                                        inner join doc_tipo on doc_tipo.id = fin_movimiento_encabezado.id_doc_tipo
                                        inner join doc_estatus on doc_estatus.id = fin_movimiento_encabezado.id_doc_estatus
                                        left join proveedor on proveedor.id = fin_movimiento_encabezado.id_proveedor
                                        left join cliente on cliente.id = fin_movimiento_encabezado.id_cliente
                                        left join rh_empleado on rh_empleado.id = fin_movimiento_encabezado.id_rh_empleado
                                        left join fin_concepto on fin_concepto.id = fin_movimiento_encabezado.id_fin_concepto
                                    where fin_movimiento_encabezado.id = substring(d1, 2)::bigint
                                    )
                                else
                                    d1
                            end as "value",
                            1 as "vertex",
                            1 as "parent",
                            case
                                when substring(d1, 1, 1) = 'V' then 'port;fillColor=#ffefa0' -- Amarillo	Ventas
                                when substring(d1, 1, 1) = 'C' then 'port;fillColor=#e8ffff;dashed=true;' -- Azul	Compras
                                when substring(d1, 1, 1) = 'R' then 'port;fillColor=#ff91b6;dashed=true;' -- Fiusha	Requisicion
                                when substring(d1, 1, 1) = 'F' then 'port;fillColor=#ccf6c8' -- Verde	Movimiento Financiero
                                when substring(d1, 1, 1) = 'G' then 'port;fillColor=#edcfa9' -- Cafe	Gastos
                                when substring(d1, 1, 1) = 'M' then 'port;fillColor=#e8e8e8' -- Gris	Mantenimiento
                                when substring(d1, 1, 1) = 'P' then 'port;fillColor=#f9a4a4' -- Rojo	Solicitud Pago Proveedor
                            end as "style"
                        ),
                        xmlelement(
                            name "mxGeometry",
                            xmlattributes(
                                0 as "x",
                                0 as "y",
                                200 as "width",
                                70 as "height",
                                'geometry' as "as"
                            )
                        )
                    ) as xml
            from (
                select
                    split_part(registro, '|', 1) d1
                from datos
                union all
                select
                    split_part(registro, '|', 2) d2
                from datos
            ) info
            union all
            select
                xmlelement(
                        name "mxCell",
                        xmlattributes(
                            'edge-' || row_number() over () as "id",
                            --'Enlace' as "value",
                            1 as "edge",
                            1 as "parent",
                            split_part(registro, '|', 1) as "source",
                            split_part(registro, '|', 2) as "target",
                            'strokeWidth=4' as "style"
                        ),
                        xmlelement(
                            name "mxGeometry",
                            xmlattributes(
                                1 as "relative",
                                'geometry' as "as"
                            )
                        )
                    )
            from datos
        ) informacion
        into Respuesta;
    end if;
    if coalesce(numeroventa, -1) < 0 then
        Fondo := (select sp_doc_relacion_fondo(NumeroVenta, NumeroCompra, NumeroFinanza, NumeroGasto, NumeroMtto));
        if Fondo is null then
            Fondo := (select array[numeroventa, numerocompra, numerofinanza, numerogasto, numeromtto]);
        end if;
        select
            xmlelement(
                name "mxGraphModel",
                xmlelement(
                    name "root",
                    xmlelement(
                        name "mxCell",
                        xmlattributes(
                            0 as "id"
                        )
                    ),
                    xmlelement(
                        name "mxCell",
                        xmlattributes(
                            1 as "id",
                            0 as "parent"
                        )
                    ),
                    xmlagg(xml)
                )
            )
        from (
            with datos as (
                select
                    distinct unnest(sp_doc_relacion_diagrama(Fondo[1], Fondo[2], Fondo[3], Fondo[4], Fondo[5])) as registro
            )
            select
                distinct on (d1)
                xmlelement(
                        name "mxCell",
                        xmlattributes(
                            d1 as "id",
                            case
                                when substring(d1, 1, 1) = 'V' then
                                    (select
                                        '<html>' || doc_tipo.prefijo || lpad(coalesce(doc_venta_encabezado.folio, 0)::varchar, 7, '0')
                                        ||  '<br/>' || doc_estatus.descripcion
                                        ||  '<br/>' || (cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_venta_encabezado_total_select(doc_venta_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_venta_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_venta_encabezado.id_doc_tipo
                                        inner join cliente on cliente.id = doc_venta_encabezado.id_cliente
                                        inner join doc_estatus on doc_estatus.id = doc_venta_encabezado.id_doc_estatus
                                    where doc_venta_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'C' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>C:' || doc_estatus.descripcion
                                        ||  '<br/>' || (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_compra_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                                        inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                                    where doc_compra_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'R' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>R:' || doc_estatus.descripcion
                                        ||  '<br/>' || (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_compra_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                                        inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                                    where doc_compra_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'P' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>P:' || doc_estatus.descripcion
                                        ||  '<br/>' || (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                        ||  '<br/>' || to_char(coalesce(sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id), 0.0), '9,999,990D00')
                                        || '</html>'
                                    from doc_compra_encabezado
                                        inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                                        inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                                    where doc_compra_encabezado.id = substring(d1, 2)::bigint
                                    )
                                when substring(d1, 1, 1) = 'F' then
                                    (select
                                        '<html><b>' || doc_tipo.prefijo || lpad(coalesce(fin_movimiento_encabezado.folio, 0)::varchar, 7, '0') || '</b>'
                                        ||  '<br/>' || doc_estatus.descripcion
                                        ||  '<br/>' || case
                                            when fin_movimiento_encabezado.id_proveedor is not null then
                                                (proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno)
                                            when fin_movimiento_encabezado.id_cliente is not null then
                                                (cliente.nombre || ' ' || cliente.paterno || ' ' || cliente.materno)
                                            when fin_movimiento_encabezado.id_rh_empleado is not null then
                                                (rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno)
                                            when fin_movimiento_encabezado.id_fin_concepto is not null then
                                                fin_concepto.descripcion
                                        end
                                        ||  '<br/>' || to_char(fin_movimiento_encabezado.cantidad, '9,999,990D00')
                                        || '</html>'
                                    from fin_movimiento_encabezado
                                        inner join doc_tipo on doc_tipo.id = fin_movimiento_encabezado.id_doc_tipo
                                        inner join doc_estatus on doc_estatus.id = fin_movimiento_encabezado.id_doc_estatus
                                        left join proveedor on proveedor.id = fin_movimiento_encabezado.id_proveedor
                                        left join cliente on cliente.id = fin_movimiento_encabezado.id_cliente
                                        left join rh_empleado on rh_empleado.id = fin_movimiento_encabezado.id_rh_empleado
                                        left join fin_concepto on fin_concepto.id = fin_movimiento_encabezado.id_fin_concepto
                                    where fin_movimiento_encabezado.id = substring(d1, 2)::bigint
                                    )
                                else
                                    d1
                            end as "value",
                            1 as "vertex",
                            1 as "parent",
                            case
                                when substring(d1, 1, 1) = 'V' then 'port;fillColor=#ffefa0' -- Amarillo	Ventas
                                when substring(d1, 1, 1) = 'C' then 'port;fillColor=#e8ffff;dashed=true;' -- Azul	Compras
                                when substring(d1, 1, 1) = 'R' then 'port;fillColor=#ff91b6;dashed=true;' -- Fiusha	Requisicion
                                when substring(d1, 1, 1) = 'F' then 'port;fillColor=#ccf6c8' -- Verde	Movimiento Financiero
                                when substring(d1, 1, 1) = 'G' then 'port;fillColor=#edcfa9' -- Cafe	Gastos
                                when substring(d1, 1, 1) = 'M' then 'port;fillColor=#e8e8e8' -- Gris	Mantenimiento
                                when substring(d1, 1, 1) = 'P' then 'port;fillColor=#f9a4a4' -- Rojo	Solicitud Pago Proveedor
                            end as "style"
                        ),
                        xmlelement(
                            name "mxGeometry",
                            xmlattributes(
                                0 as "x",
                                0 as "y",
                                200 as "width",
                                70 as "height",
                                'geometry' as "as"
                            )
                        )
                    ) as xml
            from (
                select
                    split_part(registro, '|', 1) d1
                from datos
                union all
                select
                    split_part(registro, '|', 2) d2
                from datos
            ) info
            union all
            select
                xmlelement(
                        name "mxCell",
                        xmlattributes(
                            'edge-' || row_number() over () as "id",
                            --'Enlace' as "value",
                            1 as "edge",
                            1 as "parent",
                            split_part(registro, '|', 1) as "source",
                            split_part(registro, '|', 2) as "target",
                            'strokeWidth=4' as "style"
                        ),
                        xmlelement(
                            name "mxGeometry",
                            xmlattributes(
                                1 as "relative",
                                'geometry' as "as"
                            )
                        )
                    )
            from datos
        ) informacion
        into Respuesta;
    end if;
	--==================================================================================================================
	-- Genermos la respuesta
	--==================================================================================================================
	return Respuesta;
end;
$$;