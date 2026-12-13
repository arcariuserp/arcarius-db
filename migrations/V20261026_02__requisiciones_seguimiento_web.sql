-- PostgreSQL 13+. Revisar en cada cliente; no ejecutar desde el agente.
-- Los listados usan las funciones desktop, conservando sus firmas.
begin;

do $preflight$
begin
    if to_regprocedure('compra.get_requisicion_seguimiento(bigint,character varying,boolean)') is null
        or to_regprocedure('compra.get_requisicion_seguimiento_detalle_v11(bigint,character varying)') is null
        or to_regprocedure('compra.get_seguimiento_requisicion_producto_v11(bigint,character varying,refcursor)') is null then
        raise exception 'Instale las tres funciones desktop de seguimiento de requisiciones.';
    end if;
    if not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'compra' and p.proname = 'set_agrupa'
            and p.pronargs >= 4 and p.pronargs - p.pronargdefaults <= 4)
        or not exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'compra' and p.proname = 'set_convierte_v11'
            and p.pronargs >= 3 and p.pronargs - p.pronargdefaults <= 3) then
        raise exception 'Verifique set_agrupa (4 parametros) y set_convierte_v11 (3 parametros) contra Desktop.';
    end if;
    -- PREPARE valida resolucion de firmas sin ejecutar procesos ni generar documentos.
    execute 'prepare arc_requisicion_validar_conversion(bigint,bigint,bigint) as select compra.set_convierte_v11($1,$2,$3)';
    execute 'deallocate arc_requisicion_validar_conversion';
    execute 'prepare arc_requisicion_validar_agrupacion(varchar,bigint,bigint,boolean) as select compra.set_agrupa($1,$2,$3,$4)';
    execute 'deallocate arc_requisicion_validar_agrupacion';
end;
$preflight$;

create or replace function compra.get_requisicion_seguimiento_documentos_web(
    p_empleado bigint, p_referencia varchar, p_historico boolean
) returns jsonb language sql as $$
    select coalesce(jsonb_agg(to_jsonb(datos) order by datos.fecha, datos.id), '[]'::jsonb)
    from (
        -- El historial de autorizaciones puede repetir una requisicion.
        select distinct on (r.id) r.id, h.id_doc_tipo, r."Proveedor" proveedor,
            r."Empleado" empleado, r."Proyecto [P]" proyecto, r."Centro Costo [CC]" centro_costo,
            r."Fecha" fecha, r."Fecha Entrega" fecha_entrega, r."Dias para Entrega" dias,
            r."Dias Solicitado" dias_solicitado, r."Dias desde Autorizo" dias_autorizado,
            r."Folio" folio, r."Referencia [R]" referencia, r."Estatus" estatus,
            r."Autorizado" autorizado, r."Moneda" moneda, r."Total" total, r."Comentario [C]" comentario
        from compra.get_requisicion_seguimiento(p_empleado, p_referencia, p_historico) r
        join public.doc_compra_encabezado h on h.id = r.id and h.id_doc_tipo = 1042
        where exists (
            select 1 from public.rh_empleado_doc_estatus_visible v
            where v.id_rh_empleado = p_empleado and v.id_doc_tipo = h.id_doc_tipo
                and v.id_doc_estatus = h.id_doc_estatus
        )
        order by r.id, r."Autorizado" desc nulls last
    ) datos;
$$;

create or replace function compra.get_requisicion_seguimiento_detalle_web(
    p_empleado bigint, p_ids varchar, p_historico boolean
) returns jsonb language plpgsql as $$
declare
    v_ids bigint[];
    v_resultado jsonb;
begin
    if coalesce(p_ids, '') !~ '^[0-9]+(,[0-9]+)*$' then
        raise exception 'Seleccione requisiciones validas.';
    end if;
    select array_agg(distinct id) into v_ids from unnest(string_to_array(p_ids, ',')::bigint[]) id;
    if cardinality(v_ids) > 500 or exists (select 1 from unnest(v_ids) id where id <= 0) then
        raise exception 'La seleccion de requisiciones no es valida (maximo 500).';
    end if;
    p_ids := array_to_string(v_ids, ',');
    if exists (
        select 1 from unnest(v_ids) as solicitadas(id)
        where not exists (
            select 1 from public.doc_compra_encabezado h
            where h.id = solicitadas.id and h.id_doc_tipo = 1042
                and case when p_historico then h.id_doc_estatus in (4, 24) else h.id_doc_estatus = 21 end
                and exists (select 1 from public.rh_empleado_doc_estatus_visible v
                    where v.id_rh_empleado = p_empleado and v.id_doc_tipo = h.id_doc_tipo
                        and v.id_doc_estatus = h.id_doc_estatus)
        )
    ) then
        raise exception 'Una requisicion ya no esta disponible o no es visible para el usuario.';
    end if;

    with relacionados as (
        select r.id_doc_compra_detalle,
            sum(coalesce(r.solicitado, 0)) solicitado,
            string_agg(distinct r.folios, ', ' order by r.folios) ordenes,
            max(r.fecha) fecha_orden,
            jsonb_agg(to_jsonb(r)) relaciones
        from compra.get_requisicion_seguimiento_detalle_v11(p_empleado, p_ids) r
        group by r.id_doc_compra_detalle
    ), partidas as (
        -- Una fila por partida origen, no una fila seleccionable por orden relacionada.
        -- El join externo tambien recupera partidas cuyas unicas ordenes fueron canceladas.
        select d.id, h.id id_requisicion,
            t.prefijo || lpad(h.folio::varchar, 7, '0') folio_requisicion,
            d.codigo, d.cantidad, coalesce(d.cantidad_disponible, 0) disponible,
            u.descripcion unidad, coalesce(nullif(d.descripcion, ''), producto.descripcion) descripcion,
            d.observaciones, coalesce(r.solicitado, 0) solicitado,
            greatest(d.cantidad - coalesce(d.cantidad_disponible, 0) - coalesce(r.solicitado, 0), 0) pendiente,
            coalesce(r.ordenes, '') ordenes, r.fecha_orden,
            coalesce(r.relaciones, '[]'::jsonb) relaciones
        from public.doc_compra_detalle d
        join public.doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
        join public.doc_tipo t on t.id = h.id_doc_tipo
        join public.inv_producto producto on producto.id = d.id_inv_producto
        left join public.producto_unidad_equivale_detalle equivalencia
            on equivalencia.id = coalesce(d.id_producto_unidad_equivale_detalle,
                producto.id_producto_unidad_equivale_detalle_entrada)
        left join public.producto_unidad u on u.id = equivalencia.id_producto_unidad
        left join relacionados r on r.id_doc_compra_detalle = d.id
        where h.id = any(v_ids) and d.costo_tipo = 1
    )
    select coalesce(jsonb_agg(to_jsonb(p) order by p.id_requisicion, p.id), '[]'::jsonb)
    into v_resultado from partidas p;
    return v_resultado;
end;
$$;

create or replace function compra.get_requisicion_seguimiento_destinos_web(
    p_empleado bigint, p_modo varchar, p_id bigint
) returns jsonb language plpgsql as $$
declare
    v_tipo bigint;
    v_resultado jsonb;
begin
    if p_modo not in ('convertir', 'partidas') then
        raise exception 'Proceso de requisicion no valido.';
    end if;
    if p_modo = 'convertir' then
        select h.id_doc_tipo into v_tipo from public.doc_compra_encabezado h
        where h.id = p_id and h.id_doc_tipo = 1042 and h.id_doc_estatus = 21
            and exists (select 1 from public.rh_empleado_doc_estatus_visible v
                where v.id_rh_empleado = p_empleado and v.id_doc_tipo = h.id_doc_tipo
                    and v.id_doc_estatus = h.id_doc_estatus);
        if not found then raise exception 'Seleccione una requisicion autorizada y visible.'; end if;
    end if;
    select coalesce(jsonb_agg(to_jsonb(t) order by t.descripcion), '[]'::jsonb)
    into v_resultado
    from (
        select dt.id, dt.descripcion from public.doc_tipo dt
        where dt.modulo in (18, 22, 83)
            and exists (select 1 from public.doc_permiso p
                where p.id_rh_empleado = p_empleado and p.id_doc_tipo = dt.id)
            and dt.id in (
                select trim(valor)::bigint from public.cfg_documento cfg
                    cross join lateral unnest(string_to_array(cfg.cadena::varchar, ',')) as valores(valor)
                where cfg.id = 417 and trim(valor) ~ '^[0-9]+$'
            )
            and (p_modo = 'partidas' or exists (select 1 from public.doc_tipo_conversion c
                where c.id_doc_tipo = v_tipo and c.id_doc_tipo2 = dt.id))
    ) t;
    return v_resultado;
end;
$$;

create or replace function compra.procesa_requisicion_seguimiento_web(
    p_empleado bigint, p_modo varchar, p_id bigint, p_destino bigint, p_partidas varchar, p_agrupar boolean
) returns bigint language plpgsql as $$
declare
    v_partidas bigint[];
    v_requisiciones varchar;
    v_validas jsonb;
    v_ids varchar;
    v_previo bigint;
    v_resultado bigint;
begin
    if p_modo = 'convertir' then
        if coalesce(p_partidas, '') <> '' then
            raise exception 'Convertir utiliza la requisicion completa, no una seleccion de partidas.';
        end if;
        perform h.id from public.doc_compra_encabezado h where h.id = p_id for update;
    elsif p_modo = 'partidas' then
        if coalesce(p_partidas, '') !~ '^[0-9]+(,[0-9]+)*$' then
            raise exception 'Seleccione al menos una partida valida.';
        end if;
        select array_agg(distinct id order by id) into v_partidas
        from unnest(string_to_array(p_partidas, ',')::bigint[]) id;
        if cardinality(v_partidas) > 500 or exists (select 1 from unnest(v_partidas) id where id <= 0) then
            raise exception 'La seleccion de partidas no es valida (maximo 500).';
        end if;
        -- Serializa generacion total/parcial sobre las mismas requisiciones.
        perform h.id from public.doc_compra_encabezado h
        where h.id in (select d.id_doc_compra_encabezado from public.doc_compra_detalle d where d.id = any(v_partidas))
        order by h.id for update;
        perform d.id from public.doc_compra_detalle d where d.id = any(v_partidas) order by d.id for update;
        if (select count(*) from public.doc_compra_detalle d where d.id = any(v_partidas)) <> cardinality(v_partidas) then
            raise exception 'Una partida seleccionada ya no existe.';
        end if;
        select string_agg(distinct d.id_doc_compra_encabezado::varchar, ',')
        into v_requisiciones from public.doc_compra_detalle d where d.id = any(v_partidas);
        v_validas := compra.get_requisicion_seguimiento_detalle_web(p_empleado, v_requisiciones, false);
        if exists (
            select 1 from unnest(v_partidas) as seleccion(id)
            where not exists (select 1 from jsonb_array_elements(v_validas) partida
                where (partida ->> 'id')::bigint = seleccion.id and (partida ->> 'pendiente')::numeric > 0)
        ) then
            raise exception 'Una partida no es visible, no es material o ya no tiene cantidad pendiente.';
        end if;
        if (
            select count(distinct (h.id_proveedor, h.id_fin_moneda, h.id_inv_almacen))
            from public.doc_compra_detalle d
            join public.doc_compra_encabezado h on h.id = d.id_doc_compra_encabezado
            where d.id = any(v_partidas)
        ) > 1 then
            raise exception 'Las partidas deben pertenecer al mismo proveedor, moneda y almacen.';
        end if;
    else
        raise exception 'Proceso de requisicion no valido.';
    end if;

    if not exists (
        select 1 from jsonb_array_elements(compra.get_requisicion_seguimiento_destinos_web(
            p_empleado, p_modo, p_id)) t where (t ->> 'id')::bigint = p_destino
    ) then
        raise exception 'El tipo destino no esta autorizado o no esta configurado en la opcion 417.';
    end if;
    if p_modo = 'convertir' then
        -- Misma validacion previa al estatus CONVERTIDA que Desktop.
        select previo.id_doc_estatus into v_previo
        from public.doc_estatus_tipo conversion
        join public.doc_estatus_tipo previo on previo.id = conversion.id_anterior
        where conversion.id_doc_tipo = 1042 and conversion.id_doc_estatus = 4;
        if v_previo > 0 and not exists (
            select 1 from public.doc_compra_estatus e
            where e.id_doc_compra_encabezado = p_id and e.id_doc_estatus = v_previo
        ) then
            raise exception 'La requisicion no tiene el estatus previo necesario para convertir.';
        end if;
        if not exists (
            select 1 from jsonb_array_elements(compra.get_requisicion_seguimiento_detalle_web(
                p_empleado, p_id::varchar, false)) d where (d ->> 'pendiente')::numeric > 0
        ) then return -2; end if;
        v_resultado := compra.set_convierte_v11(p_empleado, p_id, p_destino);
    else
        v_ids := array_to_string(v_partidas, ',');
        v_resultado := compra.set_agrupa(v_ids, p_empleado, p_destino, coalesce(p_agrupar, false));
    end if;
    if v_resultado > 0 then
        update public.doc_compra_encabezado set id_rh_empleado = p_empleado where id = v_resultado;
    end if;
    return v_resultado;
end;
$$;

create or replace function compra.get_requisicion_seguimiento_productos_web(
    p_empleado bigint, p_referencia varchar
) returns jsonb language plpgsql as $$
declare
    v_cursor refcursor;
    v_registro record;
    v_fila jsonb;
    v_datos jsonb := '[]'::jsonb;
    v_columnas jsonb := '[]'::jsonb;
    v_detalles jsonb;
    v_detalle jsonb;
    v_documento bigint := -1;
    v_autorizado date;
    v_clave text;
    v_vistos text[] := array[]::text[];
begin
    v_cursor := compra.get_seguimiento_requisicion_producto_v11(p_empleado, p_referencia, 'requisiciones_web_productos');
    loop
        fetch v_cursor into v_registro;
        exit when not found;
        v_fila := to_jsonb(v_registro);
        if v_documento <> (v_fila ->> 'IdDocCompra')::bigint then
            v_documento := (v_fila ->> 'IdDocCompra')::bigint;
            select jsonb_object_agg(d ->> 'id', d) into v_detalles
            from jsonb_array_elements(compra.get_requisicion_seguimiento_detalle_web(
                p_empleado, v_documento::varchar, false)) d;
            select max(e.fecha)::date into v_autorizado from public.doc_compra_estatus e
            where e.id_doc_compra_encabezado = v_documento and e.id_doc_estatus = 21;
        end if;
        v_detalle := v_detalles -> (v_fila ->> 'Id');
        v_clave := (v_fila ->> 'Id') || ':' || (v_fila ->> 'Id2');
        if coalesce((v_detalle ->> 'pendiente')::numeric, 0) > 0 and not v_clave = any(v_vistos) then
            if (v_fila ->> 'Id2')::bigint = -1 then
                v_fila := v_fila || jsonb_build_object(
                    'Entregado', v_detalle -> 'solicitado', 'Disponible', v_detalle -> 'disponible',
                    'Faltante', v_detalle -> 'pendiente', 'FechaAutorizado', v_autorizado);
            end if;
            v_vistos := array_append(v_vistos, v_clave);
            v_datos := v_datos || jsonb_build_array(v_fila);
            if v_columnas = '[]'::jsonb then
                select jsonb_agg(llave order by llave) into v_columnas
                from jsonb_object_keys(v_fila) as campos(llave);
            end if;
        end if;
    end loop;
    close v_cursor;
    return jsonb_build_object('datos', v_datos, 'columnas', v_columnas);
end;
$$;

-- Corregir el alias del estado del documento destino sin reemplazar personalizaciones.
do $cursor_fix$
declare
    v_definicion text;
begin
    select pg_get_functiondef(
        'compra.get_seguimiento_requisicion_producto_v11(bigint,character varying,refcursor)'::regprocedure)
    into v_definicion;
    if position('dce.id_doc_estatus not in(1,3,29)' in v_definicion) > 0 then
        null;
    elsif position('doc_compra_encabezado.id_doc_estatus not in(1,3,29)' in v_definicion) > 0 then
        execute replace(v_definicion, 'doc_compra_encabezado.id_doc_estatus not in(1,3,29)',
            'dce.id_doc_estatus not in(1,3,29)');
    else
        raise exception 'Revise el filtro de cancelaciones del cursor personalizado de requisiciones.';
    end if;
end;
$cursor_fix$;

commit;
