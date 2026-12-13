/*
funcion para mostrar el detalle de los documentos de compra, productos , materiales y servicios por recibir.
*/

create or replace function compra.get_seguimiento_compra_producto_v11(p_id_rh_empleado bigint, p_descripcion character varying, p_historico boolean, micursor refcursor) returns refcursor
	language plpgsql
as $$
DECLARE
    _cols  text;
    _sql   text;
    v_like text;
BEGIN
    -- =====================================================================
    -- Normalizamos filtro de búsqueda:
    --   NULL / '' => no filtra
    --   texto     => '%texto%'
    -- =====================================================================
    v_like := nullif(btrim(p_descripcion), '');
    if v_like is not null then
        v_like := '%' || v_like || '%';
    end if;

    -- =====================================================================
    -- 1) Columnas dinámicas (idealmente también filtradas por v_like)
    -- =====================================================================
    select
        coalesce(
            string_agg(
                format(
                    ', max(extras.valor) filter (where extras.llave=%L) as %I',
                    llaves.llave,
                    llaves.llave
                ),
                '' order by llaves.llave
            ),
            ''
        )
    into _cols
    from (
        -- Atributos
        select distinct inv_atributo.descripcion as llave
        from public.doc_compra_detalle_atributo
            inner join public.inv_atributo on inv_atributo.id = doc_compra_detalle_atributo.id_inv_atributo
            inner join public.doc_compra_detalle on doc_compra_detalle.id = doc_compra_detalle_atributo.id_doc_compra_detalle
            inner join public.doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
            inner join public.inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
        where
            doc_compra_detalle.costo_tipo = 1
            and doc_compra_encabezado.id_doc_estatus in(
                select rh_empleado_doc_estatus_visible.id_doc_estatus
                from public.rh_empleado_doc_estatus_visible
                where
                    rh_empleado_doc_estatus_visible.id_rh_empleado = p_id_rh_empleado
                    and rh_empleado_doc_estatus_visible.id_doc_tipo in(
                        select array_a_registro::bigint
                        from public.array_a_registro(
                            cast('{' || (select cadena::varchar from public.cfg_documento where id = 402) || '}' as varchar[])
                        )
                    )
            )
            and doc_compra_encabezado.id_doc_tipo in(
                select array_a_registro::bigint
                from public.array_a_registro(
                    cast('{' || (select cadena::varchar from public.cfg_documento where id = 402) || '}' as varchar[])
                )
            )
            and case when p_historico then
                doc_compra_encabezado.id_doc_estatus in(4, 24)
            else
                doc_compra_encabezado.id_doc_estatus in(
                    select array_a_registro::bigint
                    from public.array_a_registro(
                        cast('{' || (select cadena::varchar from public.cfg_documento where id = 403) || '}' as varchar[])
                    )
                )
            end
            and (
                v_like is null
                or concat_ws(
                    ' ',
                    doc_compra_detalle.codigo,
                    coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion),
                    coalesce(doc_compra_detalle.observaciones, '')
                ) ilike v_like
            )

        union

        -- Divisiones
        select distinct inv_division.descripcion as llave
        from public.doc_compra_detalle_division
            inner join public.inv_division_catalogo on inv_division_catalogo.id = doc_compra_detalle_division.id_inv_division_catalogo
            inner join public.inv_division on inv_division.id = inv_division_catalogo.id_inv_division
            inner join public.doc_compra_detalle on doc_compra_detalle.id = doc_compra_detalle_division.id_doc_compra_detalle
            inner join public.doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
            inner join public.inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
        where
            doc_compra_detalle.costo_tipo = 1
            and doc_compra_encabezado.id_doc_estatus in(
                select rh_empleado_doc_estatus_visible.id_doc_estatus
                from public.rh_empleado_doc_estatus_visible
                where
                    rh_empleado_doc_estatus_visible.id_rh_empleado = p_id_rh_empleado
                    and rh_empleado_doc_estatus_visible.id_doc_tipo in(
                        select array_a_registro::bigint
                        from public.array_a_registro(
                            cast('{' || (select cadena::varchar from public.cfg_documento where id = 402) || '}' as varchar[])
                        )
                    )
            )
            and doc_compra_encabezado.id_doc_tipo in(
                select array_a_registro::bigint
                from public.array_a_registro(
                    cast('{' || (select cadena::varchar from public.cfg_documento where id = 402) || '}' as varchar[])
                )
            )
            and case when p_historico then
                doc_compra_encabezado.id_doc_estatus in(4, 24)
            else
                doc_compra_encabezado.id_doc_estatus in(
                    select array_a_registro::bigint
                    from public.array_a_registro(
                        cast('{' || (select cadena::varchar from public.cfg_documento where id = 403) || '}' as varchar[])
                    )
                    union all
                    select id from public.doc_estatus where id in(22, 13, 21)
                )
            end
            and (
                v_like is null
                or concat_ws(
                    ' ',
                    doc_compra_detalle.codigo,
                    coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion),
                    coalesce(doc_compra_detalle.observaciones, '')
                ) ilike v_like
            )

        union

        -- Característica (columna fija si existe)
        select distinct 'Caracteristica' as llave
        from public.doc_compra_detalle_caracteristica
            inner join public.doc_compra_detalle on doc_compra_detalle.id = doc_compra_detalle_caracteristica.id_doc_compra_detalle
            inner join public.doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
            inner join public.inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
        where
            doc_compra_detalle.costo_tipo = 1
            and doc_compra_encabezado.id_doc_estatus in(
                select rh_empleado_doc_estatus_visible.id_doc_estatus
                from public.rh_empleado_doc_estatus_visible
                where
                    rh_empleado_doc_estatus_visible.id_rh_empleado = p_id_rh_empleado
                    and rh_empleado_doc_estatus_visible.id_doc_tipo in(
                        select array_a_registro::bigint
                        from public.array_a_registro(
                            cast('{' || (select cadena::varchar from public.cfg_documento where id = 402) || '}' as varchar[])
                        )
                    )
            )
            and doc_compra_encabezado.id_doc_tipo in(
                select array_a_registro::bigint
                from public.array_a_registro(
                    cast('{' || (select cadena::varchar from public.cfg_documento where id = 402) || '}' as varchar[])
                )
            )
            and case when p_historico then
                doc_compra_encabezado.id_doc_estatus in(4, 24)
            else
                doc_compra_encabezado.id_doc_estatus in(
                    select array_a_registro::bigint
                    from public.array_a_registro(
                        cast('{' || (select cadena::varchar from public.cfg_documento where id = 403) || '}' as varchar[])
                    )
                )
            end
            and (
                v_like is null
                or concat_ws(
                    ' ',
                    doc_compra_detalle.codigo,
                    coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion),
                    coalesce(doc_compra_detalle.observaciones, '')
                ) ilike v_like
            )
    ) as llaves;

    -- =====================================================================
    -- 2) Query final: filtramos en base_principal y colgamos conceptos/extras
    -- =====================================================================
    _sql := format($SQL$
        with base_principal as (
            select
                doc_compra_encabezado.id as "IdDocCompra",
                doc_compra_detalle.id as "Id",
                -1::bigint as "Id2",
                coalesce(doc_compra_detalle_etiqueta.descripcion, '') as "Etiqueta",
                trim(proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno) as "Proveedor",
                doc_tipo.prefijo || lpad(coalesce(doc_compra_encabezado.folio, 0)::varchar, 7, '0') as "Folio",
                doc_estatus.descripcion || '|' || doc_estatus.color || '|' || public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')) as "Estatus",
                doc_compra_encabezado.fecha::date as "Fecha",
                doc_compra_encabezado.fecha_entrega as "FechaEntrega",
                case
                    when (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date) between 0 and 9 then
                        '{nodo_verde}' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
                    when (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date) > 10 then
                        '{nodo_azul}' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
                    when (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date) < 0 then
                        '{nodo_rojo}' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
                    else
                        '' || (coalesce(doc_compra_encabezado.fecha_entrega, current_date) - current_date)
                end as dias,
                solicitante.nombre as "Solicitante",
                doc_compra_detalle.codigo as "Codigo",
                doc_compra_detalle.cantidad::numeric as "Cantidad",
                coalesce(entregados.cantidad, 0)::numeric as "Entregado",
                (doc_compra_detalle.cantidad - coalesce(entregados.cantidad, 0))::numeric as "Faltante",
                producto_unidad_equivale_detalle.descripcion as "Unidad",
                coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) as "Descripcion",
                coalesce(doc_compra_detalle.observaciones, '') as "Observaciones",
                coalesce('[' || crm_proyecto.codigo || '] ' || crm_proyecto.descripcion, '') as "Proyecto",
                cc_lista.descripcion as "Centro Costo",
                doc_compra_detalle.precio::numeric as "Costo",
                doc_compra_detalle.descuento::numeric as "Descuento",
                doc_compra_detalle.importe::numeric as "Importe"
            from doc_compra_detalle
                inner join doc_compra_encabezado
                    on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
                inner join doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                inner join proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
                inner join inv_producto
                    on inv_producto.id = doc_compra_detalle.id_inv_producto
                inner join producto_unidad_equivale_detalle
                    on producto_unidad_equivale_detalle.id =
                        coalesce(
                            doc_compra_detalle.id_producto_unidad_equivale_detalle,
                            inv_producto.id_producto_unidad_equivale_detalle_entrada
                        )
                left join doc_compra_detalle_etiqueta
                    on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
                left join crm_proyecto on crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
                left join cc_lista on cc_lista.id = doc_compra_encabezado.id_cc_lista
                left join lateral(
                    select
                        sum(dcd.cantidad) cantidad
                    from public.doc_compra_encabezado dce
                        inner join public.doc_compra_detalle dcd on dcd.id_doc_compra_encabezado = dce.id
                        inner join public.doc_compra_detalle_relacion
                            on doc_compra_detalle_relacion.id_doc_compra_detalle_destino = dcd.id
                            and doc_compra_detalle_relacion.id_doc_compra_detalle_origen = doc_compra_detalle.id
                    where
                        dce.id_doc_estatus not in(1,3,29)
                ) as entregados on true
                left join lateral(
                    select rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno as nombre
                    from rh_empleado
                        inner join doc_compra_estatus
                            on doc_compra_estatus.id_rh_empleado = rh_empleado.id
                            and doc_compra_estatus.id_doc_estatus = 22
                    where doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
                    order by doc_compra_estatus.id desc limit 1
                ) as solicitante on true
            where
                doc_compra_detalle.costo_tipo = 1
                and (doc_compra_detalle.cantidad - coalesce(entregados.cantidad, 0)) > 0
                and doc_compra_encabezado.id_doc_estatus in(
                    select rh_empleado_doc_estatus_visible.id_doc_estatus
                    from rh_empleado_doc_estatus_visible
                    where
                        rh_empleado_doc_estatus_visible.id_rh_empleado = $1
                        and rh_empleado_doc_estatus_visible.id_doc_tipo in(
                            select array_a_registro::bigint
                            from array_a_registro(
                                cast('{' || (select cadena::varchar from cfg_documento where id = 402) || '}' as varchar[])
                            )
                        )
                )
                and doc_compra_encabezado.id_doc_tipo in(
                    select array_a_registro::bigint
                    from array_a_registro(
                        cast('{' || (select cadena::varchar from cfg_documento where id = 402) || '}' as varchar[])
                    )
                )
                and case when $3 then
                    doc_compra_encabezado.id_doc_estatus in(4, 24)
                else
                    doc_compra_encabezado.id_doc_estatus in(
                        select array_a_registro::bigint
                        from array_a_registro(
                            cast('{' || (select cadena::varchar from cfg_documento where id = 403) || '}' as varchar[])
                        )
                        union all
                        select id from doc_estatus where id in(22, 13, 21)
                    )
                end
                -- ✅ Filtro por "referencia o descripción"
                -- Aquí puedes extender la concatenación si deseas incluir otros campos.
                and (
                    $2 is null
                    or concat_ws(
                        ' ',
                        doc_compra_detalle.codigo,
                        coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion),
                        coalesce(doc_compra_detalle.observaciones, ''),
                        coalesce(crm_proyecto.codigo, ''),
                        coalesce(crm_proyecto.descripcion, ''),
                        coalesce(cc_lista.descripcion, '')
                    ) ilike $2
                )
        ),
        base_concepto as (
            select
                base_principal."IdDocCompra" as "IdDocCompra",
                base_principal."Id" as "Id",
                doc_compra_detalle_concepto.id as "Id2",
                ''::varchar as "Etiqueta",
                ''::varchar as "Proveedor",
                ''::varchar as "Folio",
                ''::varchar as "Estatus",
                null::date as "Fecha",
                null::date as "FechaEntrega",
                ''::varchar as dias,
                ''::varchar as "Solicitante",
                ''::varchar as "Codigo",
                0.00::numeric as "Cantidad",
                0.00::numeric as "Entregado",
                0.00::numeric as "Faltante",
                ''::varchar as "Unidad",
                ('[comentario]' || doc_compra_detalle_concepto.descripcion)::varchar as "Descripcion",
                ''::varchar as "Observaciones",
                ''::varchar as "Proyecto",
                ''::varchar as "Centro Costo",
                0.00::numeric as "Costo",
                0.00::numeric as "Descuento",
                doc_compra_detalle_concepto.importe::numeric as "Importe"
            from doc_compra_detalle_concepto
                inner join base_principal on base_principal."Id" = doc_compra_detalle_concepto.id_doc_compra_detalle
        ),
        base as (
            select * from base_principal
            union all
            select * from base_concepto
        ),
        extras as (
            -- Atributos (solo de los detalles filtrados)
            select
                doc_compra_detalle_atributo.id_doc_compra_detalle as id_doc_compra_detalle,
                inv_atributo.descripcion::text as llave,
                coalesce(doc_compra_detalle_atributo.texto, doc_compra_detalle_atributo.valor::varchar)::text as valor
            from doc_compra_detalle_atributo
                inner join inv_atributo on inv_atributo.id = doc_compra_detalle_atributo.id_inv_atributo
                inner join base_principal on base_principal."Id" = doc_compra_detalle_atributo.id_doc_compra_detalle

            union all

            -- Divisiones (solo de los detalles filtrados)
            select
                doc_compra_detalle_division.id_doc_compra_detalle as id_doc_compra_detalle,
                inv_division.descripcion::text as llave,
                inv_division_catalogo.descripcion::text as valor
            from doc_compra_detalle_division
                inner join inv_division_catalogo on inv_division_catalogo.id = doc_compra_detalle_division.id_inv_division_catalogo
                inner join inv_division on inv_division.id = inv_division_catalogo.id_inv_division
                inner join base_principal on base_principal."Id" = doc_compra_detalle_division.id_doc_compra_detalle

            union all

            -- Características (agregadas, solo de los detalles filtrados)
            select
                doc_compra_detalle_caracteristica.id_doc_compra_detalle as id_doc_compra_detalle,
                'Caracteristica'::text as llave,
                string_agg(inv_caracteristica.codigo, ',' order by inv_caracteristica.codigo)::text as valor
            from doc_compra_detalle_caracteristica
                inner join inv_caracteristica on inv_caracteristica.id = doc_compra_detalle_caracteristica.id_inv_caracteristica
                inner join base_principal on base_principal."Id" = doc_compra_detalle_caracteristica.id_doc_compra_detalle
            group by
                doc_compra_detalle_caracteristica.id_doc_compra_detalle
        )
        select
            base."IdDocCompra",
            base."Id",
            base."Id2",
            base."Etiqueta",
            base."Proveedor",
            base."Folio",
            base."Estatus",
            base."Fecha",
            base."FechaEntrega",
            base.dias,
            base."Solicitante",
            base."Codigo",
            base."Cantidad",
            base."Entregado",
            base."Faltante",
            base."Unidad",
            base."Descripcion",
            base."Observaciones",
            base."Proyecto",
            base."Centro Costo",
            base."Costo",
            base."Descuento",
            base."Importe"
            %s
        from base
            left join extras
                on extras.id_doc_compra_detalle = base."Id"
                and base."Id2" = -1
        group by
            base."IdDocCompra",
            base."Id",
            base."Id2",
            base."Etiqueta",
            base."Proveedor",
            base."Folio",
            base."Estatus",
            base."Fecha",
            base."FechaEntrega",
            base.dias,
            base."Solicitante",
            base."Codigo",
            base."Cantidad",
            base."Entregado",
            base."Faltante",
            base."Unidad",
            base."Descripcion",
            base."Observaciones",
            base."Proyecto",
            base."Centro Costo",
            base."Costo",
            base."Descuento",
            base."Importe"
        order by
            base."IdDocCompra",
            base."Id",
            base."Id2"
    $SQL$, _cols);

    -- $1 = empleado, $2 = patrón ILIKE (con %...%) o NULL si no filtra
    open micursor for execute _sql using p_id_rh_empleado, v_like, p_historico;
    return micursor;
END;
$$;