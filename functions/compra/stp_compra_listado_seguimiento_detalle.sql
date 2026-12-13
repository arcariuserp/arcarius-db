/*
funcion para mostrar el detalle de los documentos de compra, productos , materiales y servicios.
*/

create or replace function stp_compra_listado_seguimiento_detalle(_id_rh_empleado bigint, _id_doc_compra_encabezado bigint)
returns TABLE(
    id bigint, cantidad numeric, unidad character varying, descripcion character varying, observaciones varchar,
    folios character varying,
    entregado varchar, faltante varchar, fecha timestamp without time zone, estatus character varying,

    "total partida" numeric,
    "total entregado" numeric,
    saldo numeric
    )
	language sql
as $$
    --==================================================================================================================
    -- Nombre: Jose Angeles
    -- Fecha: 2024-01-24
    -- Observaciones: Listado de información de las partidas relacionadas al documento seleccionado
    --==================================================================================================================
    with datos as (
        select
            coalesce(entrega_encabezado.id, -1) as id,
            case when doc_compra_detalle.id = lag(doc_compra_detalle.id) over (order by doc_compra_detalle.id, entrega_detalle.id) then false else true end as visible,
            doc_compra_detalle.cantidad,
            producto_unidad.descripcion as unidad,
            coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) as descripcion,
            doc_compra_detalle.observaciones,
            doc_tipo.prefijo || lpad(entrega_encabezado.folio::varchar, 7, '0') as folios,

            case when inv_producto.id_inv_producto_tipo = 2 then
                 round((partida_subtotal.importe / entrega_total.importe) * 100.0, 2) || '%'
            else
                trim(to_char(coalesce(entrega_detalle.cantidad, 0), '9,999,999,999.00'))
            end as entregado,
            case when inv_producto.id_inv_producto_tipo = 2 then
                round(100.0 - sum(coalesce( round((partida_subtotal.importe / entrega_total.importe) * 100.0, 2), 0)) over (partition by doc_compra_detalle.id order by doc_compra_detalle.id, entrega_detalle.id rows unbounded preceding), 2) || ' %'
            else
                trim(to_char(
                    doc_compra_detalle.cantidad - sum(coalesce(entrega_detalle.cantidad, 0)) over (partition by doc_compra_detalle.id order by doc_compra_detalle.id, entrega_detalle.id rows unbounded preceding)
                    , '9,999,999,999.00'
                ))
            end as faltante,
            doc_compra_estatus.fecha,
            doc_estatus.descripcion || '|' || doc_estatus.color || '|' || public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')) as estatus,

            entrega_total.importe as total_partida,
            partida_subtotal.importe as total_entregado,
            entrega_total.importe - sum(coalesce(partida_subtotal.importe, 0)) over (partition by doc_compra_detalle.id order by doc_compra_detalle.id, entrega_detalle.id rows unbounded preceding) as saldo

        from doc_compra_encabezado
            inner join doc_compra_detalle on doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
            inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
            inner join producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = inv_producto.id_producto_unidad_equivale_detalle_entrada
            inner join producto_unidad on producto_unidad.id = producto_unidad_equivale_detalle.id_producto_unidad
            left join doc_compra_detalle entrega_detalle on entrega_detalle.id_doc_compra_detalle = doc_compra_detalle.id
            left join doc_compra_encabezado entrega_encabezado on entrega_encabezado.id = entrega_detalle.id_doc_compra_encabezado
            left join doc_tipo on doc_tipo.id = entrega_encabezado.id_doc_tipo
            left join doc_compra_estatus
                on doc_compra_estatus.id_doc_compra_encabezado = entrega_encabezado.id
                and doc_compra_estatus.id_doc_estatus in(28)
            left join doc_estatus on doc_estatus.id = entrega_encabezado.id_doc_estatus
            inner join lateral (
                select
                    detalle.importe + sum(case when doc_impuesto.retencion then -1 else 1 end * doc_compra_detalle_impuesto.importe) as importe
                from doc_compra_detalle as detalle
                    inner join doc_compra_detalle_impuesto on doc_compra_detalle_impuesto.id_doc_compra_detalle = detalle.id
                    inner join doc_impuesto on doc_impuesto.id = doc_compra_detalle_impuesto.id_doc_impuesto
                where
                    detalle.id = doc_compra_detalle.id
                group by
                    detalle.id
            ) as entrega_total on true
            left join lateral (
                select
                    detalle_convertido.importe + sum(case when doc_impuesto.retencion then -1 else 1 end * doc_compra_detalle_impuesto.importe) as importe
                from doc_compra_detalle as detalle_convertido
                    inner join doc_compra_detalle_impuesto on doc_compra_detalle_impuesto.id_doc_compra_detalle = detalle_convertido.id
                    inner join doc_impuesto on doc_impuesto.id = doc_compra_detalle_impuesto.id_doc_impuesto
                where
                    detalle_convertido.id = entrega_detalle.id
                group by
                    detalle_convertido.id
            ) as partida_subtotal on true
        where
            doc_compra_encabezado.id = _id_doc_compra_encabezado
        order by
            doc_compra_detalle.id,
            entrega_detalle.id
    )
    select
        id,
        case when visible then cantidad else null end as cantidad,
        case when visible then unidad else null end as unidad,
        case when visible then descripcion else null end as descripcion,
        observaciones,
        folios,
        entregado,
        faltante,
        fecha,
        datos.estatus,
        case when visible then datos.total_partida else null end,
        datos.total_entregado,
        datos.saldo
    from datos;
$$;