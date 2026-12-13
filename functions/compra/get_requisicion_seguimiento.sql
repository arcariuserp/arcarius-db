/*
funcion para cargar datos de las requisiciones de compra y sus productos o materiales.
*/

create or replace function compra.get_requisicion_seguimiento(p_id_rh_empleado bigint, p_referencia character varying, p_historico boolean)
returns TABLE(
    id bigint, "Proveedor" text, "Empleado" text, "Proyecto [P]" text, "Centro Costo [CC]" varchar, "Fecha" date, "Fecha Entrega" date,
    "Dias para Entrega" integer, "Dias Solicitado" varchar, "Dias desde Autorizo" varchar, "Folio" text, "Referencia [R]" character varying,
    "Estatus" character varying, "Autorizado" date,
    "Moneda" character varying, "Total" numeric, "Comentario [C]" text
)
	language plpgsql
as $$
DECLARE
    v_tipo_busqueda varchar;
    v_valor_busqueda varchar;
BEGIN
    --==================================================================================================================
    -- Nombre: Jose Angeles
    -- Fecha: 2025-07-14
    -- Observaciones: Generación de requisiciones de compra que aun tienen partidas o item por generar Ordenes de
    -- Compras autorizadas en su totalidad deberán pasar a estatus de "CONVERTIDA" dichas requisiciones, en este cambio
    -- dejaran de aparecer dentro de este listado
    --==================================================================================================================
     -- Normalizamos referencia
     --==================================================================================================================
    p_referencia := trim(coalesce(p_referencia, ''));
    --==================================================================================================================
    -- Detecta formato especial, por ejemplo: F:123, P:proveedor, O:observacion
    --==================================================================================================================
    IF position(':' IN p_referencia) > 0 THEN
        v_tipo_busqueda := upper(trim(split_part(p_referencia, ':', 1)));
        v_valor_busqueda := trim(substr(p_referencia, position(':' IN p_referencia) + 1));
    ELSE
        v_tipo_busqueda := 'GENERAL';
        v_valor_busqueda := p_referencia;
    END IF;
    --==================================================================================================================
    return query
    select *
    from (
        select
            doc_compra_encabezado.id,
            proveedor.nombre || ' ' || proveedor.paterno || ' ' || proveedor.materno as proveedor,
            rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno as empleado,
            coalesce('[' || crm_proyecto.codigo || '] ' || crm_proyecto.descripcion, '') as proyecto,
            coalesce(cc_lista.descripcion, '') as centrocosto,
            doc_compra_encabezado.fecha::date as fecha,
            doc_compra_encabezado.fecha_entrega,
            doc_compra_encabezado.fecha_entrega - current_date as dias,
            case
                when doc_compra_encabezado.id_doc_estatus = 22 and (current_date - solicitudes.fecha)+1 between 0 and 9 then
                    '{nodo_verde}' || ((current_date - solicitudes.fecha)+1)::varchar
                when doc_compra_encabezado.id_doc_estatus = 22 and (current_date - solicitudes.fecha)+1 > 10 then
                    '{nodo_azul}' || ((current_date - solicitudes.fecha)+1)::varchar
                when doc_compra_encabezado.id_doc_estatus = 22 and (current_date - solicitudes.fecha)+1 < 0 then
                    '{nodo_rojo}' || ((current_date - solicitudes.fecha)+1)::varchar
                when  doc_compra_encabezado.id_doc_estatus = 22 then
                    '' || ((current_date - solicitudes.fecha)+1)::varchar
                else
                    ''
            end::varchar as kpi2,

            case
                when (current_date - autorizaciones.fecha)+1 between 0 and 9 then
                    '{nodo_verde}' || ((current_date - autorizaciones.fecha)+1)::varchar
                when (current_date - autorizaciones.fecha)+1 > 10 then
                    '{nodo_azul}' || ((current_date - autorizaciones.fecha)+1)::varchar
                when (current_date - autorizaciones.fecha)+1 < 0 then
                    '{nodo_rojo}' || ((current_date - autorizaciones.fecha)+1)::varchar
                else
                    '' || ((current_date - autorizaciones.fecha)+1)::varchar
            end::varchar as kpi,

            doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0') as folio,
            doc_compra_encabezado.referencia,
            (doc_estatus.descripcion || '|' || doc_estatus.color || '|' || public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')))::varchar as estatus,
            autorizaciones.fecha as autorizado,
            fin_moneda.simbolo2 as monada,
            public.sp_doc_compra_encabezado_total_select(doc_compra_encabezado.id) as total,
            coalesce(comentarios.comentario, '') as comentario
        from public.doc_compra_encabezado
            inner join public.doc_tipo
                on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
                AND doc_tipo.ID in(1042)      -- Requisicion Compra
            inner join public.fin_moneda on fin_moneda.id = doc_compra_encabezado.id_fin_moneda
            inner join public.doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
            inner join public.proveedor on proveedor.id = doc_compra_encabezado.id_proveedor
            inner join public.rh_empleado on rh_empleado.id = doc_compra_encabezado.id_rh_empleado
            left join public.crm_proyecto on crm_proyecto.id = doc_compra_encabezado.id_crm_proyecto
            left join public.cc_lista on cc_lista.id = doc_compra_encabezado.id_cc_lista
            left join lateral (
                select doc_compra_comentario.comentario
                from public.doc_compra_comentario
                where doc_compra_comentario.id_doc_compra_encabezado = doc_compra_encabezado.id
                order by doc_compra_comentario.id desc limit 1
            ) as comentarios on true
            left join lateral(
                select
                    doc_compra_estatus.fecha::date as fecha
                from public.doc_compra_estatus
                where
                    doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
                    and doc_compra_estatus.id_doc_estatus in(21)     -- 21	AUTORIZADO
            ) as autorizaciones on true
            left join lateral(
                select
                    doc_compra_estatus.fecha::date as fecha
                from public.doc_compra_estatus
                where
                    doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
                    and doc_compra_estatus.id_doc_estatus in(22)     -- 22	SOLICITADO
                order by doc_compra_estatus.id desc limit 1
            ) as solicitudes on true
            left join lateral(
                select
                    doc_compra_estatus.fecha::date as fecha
                from public.doc_compra_estatus
                where
                    doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
                    and doc_compra_estatus.id_doc_estatus in(13)     -- 13	APROBADO
                order by doc_compra_estatus.id desc limit 1
            ) as aprobaciones on true
        where
            case when p_historico then
                doc_compra_encabezado.id_doc_estatus in (4, 24)       -- 21	AUTORIZADO, CERRADO
            else
                doc_compra_encabezado.id_doc_estatus in (21)       -- 21	AUTORIZADO
            end
    ) as tempo
    where
        v_valor_busqueda = ''
        or (
            v_tipo_busqueda = 'GENERAL'
            AND concat_ws(
                ' ',
                tempo.proveedor,
                tempo.referencia,
                tempo.folio,
                tempo.proyecto,
                tempo.centrocosto
            ) ILIKE '%' || v_valor_busqueda || '%'
        )
        -- F: búsqueda exclusiva por folio
        OR (
            v_tipo_busqueda IN ('F', 'FOLIO')
            AND tempo.folio::varchar ILIKE '%' || v_valor_busqueda || '%'
        )

        -- O: búsqueda exclusiva por Centro Costo
        OR (
            v_tipo_busqueda in('CC', 'Centro' )
            AND tempo.centrocosto ILIKE '%' || v_valor_busqueda || '%'
        )

        -- D: búsqueda por Proyecto
        OR (
            v_tipo_busqueda in('P', 'PROYECTO')
            AND tempo.proyecto ILIKE '%' || v_valor_busqueda || '%'
        )

        -- R: búsqueda por Referencia
        OR (
            v_tipo_busqueda in('R', 'REFERENCIA')
            AND tempo.referencia ILIKE '%' || v_valor_busqueda || '%'
        )

        -- C: búsqueda por comentario
        OR (
            v_tipo_busqueda in('C', 'COMENTARIO')
            AND tempo.comentario ILIKE '%' || v_valor_busqueda || '%'
        )
    order by
        fecha
    limit
        case when p_historico then 100 else null end;
END;
$$;