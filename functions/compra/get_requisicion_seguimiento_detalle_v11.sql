/*
funcion para cargar el detalle de las partidas de una requisicion
Se pordran seleccionar varios documentos de requisicion para mostrar el detalle de las partidas
*/

create or replace function compra.get_requisicion_seguimiento_detalle_v11(_id_rh_empleado bigint, _ids character varying)
returns TABLE(
    id bigint, id_doc_compra_detalle bigint, cantidad numeric, disponible numeric, unidad character varying,
    descripcion character varying, observaciones character varying, folios character varying, solicitado numeric,
    faltante numeric, fecha timestamp without time zone, estatus character varying
)
	language sql
as $$
    --==================================================================================================================
    -- Nombre: Jose Angeles
    -- Fecha: 2025-07-14
    -- Observaciones: Listado de información de las partidas relacionadas al documento seleccionado de requisicion
    -- Se utilizaran varios ID de documentos origen para poder revisar partidas de varios documento y hacer agrupacion
    -- Fecha: 2026-07-27
    -- Observaciones: Se ajusta para retirar estatus repetidos, ya que el flujo de trabajo puede varias y volver a
    -- colocar el mismo estatus en mas de 1 ocasion
    --==================================================================================================================
    with parametros_ids as (
        select
            unnest(string_to_array(_ids, ','))::bigint as id_doc_compra_encabezado
    ),
    doc_compra_entrega_relacionada as (
        select distinct
            entrega_encabezado.id as id_doc_compra_encabezado
        from public.doc_compra_encabezado
            inner join parametros_ids on parametros_ids.id_doc_compra_encabezado = doc_compra_encabezado.id
            inner join public.doc_compra_detalle on doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
            inner join public.doc_compra_detalle_relacion on doc_compra_detalle_relacion.id_doc_compra_detalle_origen = doc_compra_detalle.id
            inner join public.doc_compra_detalle entrega_detalle on entrega_detalle.id = doc_compra_detalle_relacion.id_doc_compra_detalle_destino
            inner join public.doc_compra_encabezado entrega_encabezado on entrega_encabezado.id = entrega_detalle.id_doc_compra_encabezado
    ),
    doc_compra_estatus_ultimo as (
        select distinct on (
            doc_compra_estatus.id_doc_compra_encabezado,
            doc_compra_estatus.id_doc_estatus
        )
            doc_compra_estatus.id,
            doc_compra_estatus.id_doc_compra_encabezado,
            doc_compra_estatus.id_doc_estatus,
            doc_compra_estatus.fecha
        from public.doc_compra_estatus
            inner join doc_compra_entrega_relacionada
                on doc_compra_entrega_relacionada.id_doc_compra_encabezado = doc_compra_estatus.id_doc_compra_encabezado
        where
            doc_compra_estatus.id_doc_estatus = 21 -- AUTORIZADO
        order by
            doc_compra_estatus.id_doc_compra_encabezado,
            doc_compra_estatus.id_doc_estatus,
            doc_compra_estatus.fecha desc,
            doc_compra_estatus.id desc
    ),
    datos as (
        select
            coalesce(entrega_encabezado.id, -1) as id,
            doc_compra_detalle.id as id_doc_compra_detalle,
            case
                when doc_compra_detalle.id = lag(doc_compra_detalle.id) over (
                    order by doc_compra_detalle.id, entrega_detalle.id
                )
                then false
                else true
            end as visible,
            doc_compra_detalle.cantidad,
            doc_compra_detalle.cantidad_disponible as disponible,
            producto_unidad.descripcion as unidad,
            case
                when coalesce(doc_compra_detalle.descripcion, '') = ''
                then inv_producto.descripcion
                else doc_compra_detalle.descripcion
            end as descripcion,
            doc_compra_detalle.observaciones,
            doc_tipo.prefijo || lpad(entrega_encabezado.folio::varchar, 7, '0') as folios,
            coalesce(
                case
                    when entrega_encabezado.id_doc_estatus in (1, 3, 29)
                    then 0
                    else entrega_detalle.cantidad
                end,
                0
            ) as entregado,
            (
                doc_compra_detalle.cantidad - doc_compra_detalle.cantidad_disponible
            ) - sum(
                coalesce(
                    case
                        when entrega_encabezado.id_doc_estatus in (1, 3, 29)
                        then 0
                        else entrega_detalle.cantidad
                    end,
                    0
                )
            ) over (
                partition by doc_compra_detalle.id
                order by doc_compra_detalle.id, entrega_detalle.id
                rows unbounded preceding
            ) as faltante,
            doc_compra_estatus_ultimo.fecha,
            coalesce(entrega_encabezado.id_doc_estatus, -1) as id_doc_estatus,
            (
                doc_estatus.descripcion || '|' ||
                doc_estatus.color || '|' ||
                public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e'))
            )::varchar as estatus
        from public.doc_compra_encabezado
            inner join parametros_ids on parametros_ids.id_doc_compra_encabezado = doc_compra_encabezado.id
            inner join public.doc_compra_detalle on doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
            inner join public.inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
            inner join public.producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = inv_producto.id_producto_unidad_equivale_detalle_entrada
            inner join public.producto_unidad on producto_unidad.id = producto_unidad_equivale_detalle.id_producto_unidad
            left join public.doc_compra_detalle_relacion on doc_compra_detalle_relacion.id_doc_compra_detalle_origen = doc_compra_detalle.id
            left join public.doc_compra_detalle entrega_detalle on entrega_detalle.id = doc_compra_detalle_relacion.id_doc_compra_detalle_destino
            left join public.doc_compra_encabezado entrega_encabezado on entrega_encabezado.id = entrega_detalle.id_doc_compra_encabezado
            left join public.doc_estatus on doc_estatus.id = entrega_encabezado.id_doc_estatus
            left join public.doc_tipo on doc_tipo.id = entrega_encabezado.id_doc_tipo
            left join doc_compra_estatus_ultimo
                on doc_compra_estatus_ultimo.id_doc_compra_encabezado = entrega_encabezado.id
                and doc_compra_estatus_ultimo.id_doc_estatus = 21
        order by
            doc_compra_detalle.id,
            entrega_detalle.id
    )
    select
        datos.id,
        datos.id_doc_compra_detalle,
        case when datos.visible then datos.cantidad else null end as cantidad,
        case when datos.visible then datos.disponible else null end as disponible,
        case when datos.visible then datos.unidad else null end as unidad,
        case when datos.visible then datos.descripcion else null end as descripcion,
        datos.observaciones,
        datos.folios,
        datos.entregado,
        datos.faltante,
        datos.fecha,
        datos.estatus
    from datos
    where
        datos.id_doc_estatus not in (3, 29);
$$;