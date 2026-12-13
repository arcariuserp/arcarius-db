-- Funciones para generar recibos escolares desde pe_inscripcion.
-- Requiere objetos legacy existentes:
-- pe_plan_parametros, pe_plan_concepto, sp_doc_venta_encabezado_insert,
-- sp_doc_venta_detalle_insert, sp_precio_cliente, cfg_documento.

create schema if not exists escolar;

create or replace function escolar.genera_inscripcion(
    p_id_pe_inscripcion bigint,
    p_id_rh_empleado bigint
) returns jsonb
language plpgsql
as $function$
declare
    v_id_alumno bigint;
    v_id_cliente bigint;
    v_id_plan bigint;
    v_id_periodo bigint;
    v_fecha date;
    v_id_domicilio bigint;
    v_numero_recibos integer;
    v_numero_conceptos integer;
    v_inscripcion_concepto boolean;
    v_idx integer;
    v_doc bigint;
    v_detalle bigint;
    v_precio numeric;
    v_producto record;
    v_documentos jsonb := '[]'::jsonb;
begin
    perform set_config('search_path', 'public, escolar', true);

    select a.id_pe_alumno, a.id_pe_plan_estudio, i.id_pe_periodo, coalesce(i.fecha, current_date)
    into v_id_alumno, v_id_plan, v_id_periodo, v_fecha
    from pe_inscripcion i
    join pe_alta a on a.id = i.id_pe_alta
    where i.id = p_id_pe_inscripcion;

    if not found then
        raise exception 'No se encontro la inscripcion %', p_id_pe_inscripcion;
    end if;

    select coalesce(id_cliente, -1)
    into v_id_cliente
    from pe_alumno
    where id = v_id_alumno;

    if coalesce(v_id_cliente, -1) < 0 then
        raise exception 'El Alumno no tiene relacionado a un Padre o Tutor';
    end if;

    select numero_recibos_alta, coalesce(inscripcion_concepto, false)
    into v_numero_recibos, v_inscripcion_concepto
    from pe_plan_parametros
    where id_pe_plan_estudio = v_id_plan;

    if v_numero_recibos is null or v_numero_recibos < 0 then
        raise exception 'El Plan de Estudio no tiene configurada la informacion de recibos';
    end if;

    select count(id_inv_producto)
    into v_numero_conceptos
    from pe_plan_concepto
    where tipo = 1
      and id_pe_plan_estudio = v_id_plan;

    if v_numero_conceptos <= 0 then
        raise exception 'El Plan de Estudio no tiene configurados conceptos de Cobro';
    end if;

    select id
    into v_id_domicilio
    from cliente_domicilio
    where id_cliente = v_id_cliente
    limit 1;

    for v_idx in 1..v_numero_recibos loop
        if v_inscripcion_concepto then
            for v_producto in
                select p.id, p.descripcion
                from inv_producto p
                where p.id in (
                    select pc.id_inv_producto
                    from pe_plan_concepto pc
                    where pc.tipo = 1
                      and pc.id_pe_plan_estudio = v_id_plan
                      and pc.id_pe_periodo = v_id_periodo
                )
            loop
                select sp_doc_venta_encabezado_insert(
                    v_id_cliente,
                    (select valor::integer from cfg_documento where id = 141),
                    v_fecha,
                    (select valor::integer from cfg_documento where id = 150),
                    '',
                    '',
                    '',
                    p_id_rh_empleado,
                    v_id_domicilio
                ) into v_doc;

                if v_doc = -3 then
                    raise exception 'Los folios estan fuera de Vigencia';
                end if;
                if v_doc <= 0 then
                    raise exception 'Error al generar Recibos';
                end if;

                update doc_venta_encabezado
                set id_pe_alumno = v_id_alumno,
                    id_pe_inscripcion = p_id_pe_inscripcion
                where id = v_doc;

                select sp_precio_cliente(
                    (select valor from cfg_documento where id = 28),
                    (select valor from cfg_documento where id = 30),
                    (select valor from cfg_documento where id = 3),
                    (select codigo from inv_producto_codigo where id_inv_producto = v_producto.id limit 1)
                ) into v_precio;

                select sp_doc_venta_detalle_insert(v_doc, v_producto.id, 1, 0, v_precio)
                into v_detalle;

                v_documentos := v_documentos || jsonb_build_array(jsonb_build_object(
                    'id_doc_venta_encabezado', v_doc,
                    'id_doc_venta_detalle', v_detalle,
                    'id_inv_producto', v_producto.id
                ));
            end loop;
        else
            select sp_doc_venta_encabezado_insert(
                v_id_cliente,
                (select valor::integer from cfg_documento where id = 141),
                v_fecha,
                (select valor::integer from cfg_documento where id = 150),
                '',
                '',
                '',
                p_id_rh_empleado,
                v_id_domicilio
            ) into v_doc;

            if v_doc = -3 then
                raise exception 'Los folios estan fuera de Vigencia';
            end if;
            if v_doc <= 0 then
                raise exception 'Error al generar Recibos';
            end if;

            update doc_venta_encabezado
            set id_pe_alumno = v_id_alumno,
                id_pe_inscripcion = p_id_pe_inscripcion
            where id = v_doc;

            for v_producto in
                select p.id, p.descripcion
                from inv_producto p
                where p.id in (
                    select pc.id_inv_producto
                    from pe_plan_concepto pc
                    where pc.tipo = 1
                      and pc.id_pe_plan_estudio = v_id_plan
                      and pc.id_pe_periodo = v_id_periodo
                )
            loop
                select sp_precio_cliente(
                    (select valor from cfg_documento where id = 28),
                    (select valor from cfg_documento where id = 30),
                    (select valor from cfg_documento where id = 3),
                    (select codigo from inv_producto_codigo where id_inv_producto = v_producto.id limit 1)
                ) into v_precio;

                select sp_doc_venta_detalle_insert(v_doc, v_producto.id, 1, 0, v_precio)
                into v_detalle;

                v_documentos := v_documentos || jsonb_build_array(jsonb_build_object(
                    'id_doc_venta_encabezado', v_doc,
                    'id_doc_venta_detalle', v_detalle,
                    'id_inv_producto', v_producto.id
                ));
            end loop;
        end if;
    end loop;

    if jsonb_array_length(v_documentos) = 0 then
        raise exception 'No se generaron recibos de inscripcion; revise conceptos por periodo';
    end if;

    return jsonb_build_object(
        'tipo', 'inscripcion',
        'id_pe_inscripcion', p_id_pe_inscripcion,
        'total', jsonb_array_length(v_documentos),
        'documentos', v_documentos
    );
end;
$function$;

create or replace function escolar.genera_colegiatura(
    p_id_pe_inscripcion bigint,
    p_id_rh_empleado bigint,
    p_mes integer,
    p_anio integer
) returns jsonb
language plpgsql
as $function$
declare
    v_id_alumno bigint;
    v_id_cliente bigint;
    v_id_plan bigint;
    v_id_domicilio bigint;
    v_numero_recibos numeric;
    v_total_recibos integer;
    v_numero_conceptos integer;
    v_idx integer;
    v_offset integer;
    v_factor numeric;
    v_fecha date;
    v_doc bigint;
    v_detalle bigint;
    v_precio numeric;
    v_producto record;
    v_documentos jsonb := '[]'::jsonb;
begin
    perform set_config('search_path', 'public, escolar', true);

    if p_mes < 1 or p_mes > 12 then
        raise exception 'El mes inicial debe estar entre 1 y 12';
    end if;
    if p_anio < 1900 then
        raise exception 'El anio inicial no es valido';
    end if;

    select a.id_pe_alumno, a.id_pe_plan_estudio
    into v_id_alumno, v_id_plan
    from pe_inscripcion i
    join pe_alta a on a.id = i.id_pe_alta
    where i.id = p_id_pe_inscripcion;

    if not found then
        raise exception 'No se encontro la inscripcion %', p_id_pe_inscripcion;
    end if;

    select coalesce(id_cliente, -1)
    into v_id_cliente
    from pe_alumno
    where id = v_id_alumno;

    if coalesce(v_id_cliente, -1) < 0 then
        raise exception 'El Alumno no tiene relacionado a un Padre o Tutor';
    end if;

    select numero_recibos
    into v_numero_recibos
    from pe_plan_parametros
    where id_pe_plan_estudio = v_id_plan;

    if v_numero_recibos is null or v_numero_recibos < 0 then
        raise exception 'El Plan de Estudio no tiene configurada la informacion de recibos';
    end if;

    select count(id_inv_producto)
    into v_numero_conceptos
    from pe_plan_concepto
    where tipo = 2
      and id_pe_plan_estudio = v_id_plan;

    if v_numero_conceptos <= 0 then
        raise exception 'El Plan de Estudio no tiene configurados conceptos de Colegiatura';
    end if;

    select max(id)
    into v_id_domicilio
    from cliente_domicilio
    where id_cliente = v_id_cliente;

    v_total_recibos := ceil(v_numero_recibos)::integer;

    for v_idx in reverse v_total_recibos..1 loop
        v_offset := floor(v_numero_recibos - v_idx + 1.0)::integer;
        v_factor := case when v_numero_recibos - v_idx + 1.0 > 1.0 then 1.0 else v_numero_recibos - v_idx + 1.0 end;

        select (
            replace(replace(upper(cadena), 'MM', p_mes::text), 'YYYY', p_anio::text)::date
            + make_interval(months => v_offset)
        )::date
        into v_fecha
        from cfg_documento
        where id = 151;

        select sp_doc_venta_encabezado_insert(
            v_id_cliente,
            (select valor::integer from cfg_documento where id = 143),
            v_fecha,
            (select valor::integer from cfg_documento where id = 150),
            '',
            '',
            '',
            p_id_rh_empleado,
            v_id_domicilio
        ) into v_doc;

        if v_doc = -3 then
            raise exception 'Los folios estan fuera de Vigencia';
        end if;
        if v_doc <= 0 then
            raise exception 'Error al generar Recibos';
        end if;

        update doc_venta_encabezado
        set id_pe_alumno = v_id_alumno,
            id_pe_inscripcion = p_id_pe_inscripcion
        where id = v_doc;

        for v_producto in
            select p.id, p.descripcion
            from inv_producto p
            where p.id in (
                select pc.id_inv_producto
                from pe_plan_concepto pc
                where pc.tipo = 2
                  and pc.id_pe_plan_estudio = v_id_plan
            )
        loop
            select sp_precio_cliente(
                (select valor from cfg_documento where id = 28),
                (select valor from cfg_documento where id = 30),
                (select valor from cfg_documento where id = 3),
                (select codigo from inv_producto_codigo where id_inv_producto = v_producto.id limit 1)
            ) into v_precio;

            select sp_doc_venta_detalle_insert(v_doc, v_producto.id, 1, 0, v_precio * v_factor)
            into v_detalle;

            update doc_venta_detalle
            set descripcion = inv_producto.descripcion || ' [' || periodo.descripcion || ' ' || extract(year from doc_venta_encabezado.fecha) || ']'
            from inv_producto, periodo, doc_venta_encabezado
            where inv_producto.id = doc_venta_detalle.id_inv_producto
              and doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
              and periodo.id = extract(month from doc_venta_encabezado.fecha)
              and doc_venta_detalle.id = v_detalle;

            v_documentos := v_documentos || jsonb_build_array(jsonb_build_object(
                'id_doc_venta_encabezado', v_doc,
                'id_doc_venta_detalle', v_detalle,
                'id_inv_producto', v_producto.id,
                'fecha', v_fecha,
                'factor', v_factor
            ));
        end loop;
    end loop;

    return jsonb_build_object(
        'tipo', 'colegiatura',
        'id_pe_inscripcion', p_id_pe_inscripcion,
        'total', jsonb_array_length(v_documentos),
        'documentos', v_documentos
    );
end;
$function$;

create or replace function escolar.genera_colegiatura_anual(
    p_id_pe_inscripcion bigint,
    p_id_rh_empleado bigint
) returns jsonb
language plpgsql
as $function$
declare
    v_id_alumno bigint;
    v_id_cliente bigint;
    v_id_plan bigint;
    v_id_domicilio bigint;
    v_numero_recibos numeric;
    v_total_recibos integer;
    v_numero_conceptos integer;
    v_idx integer;
    v_doc bigint;
    v_detalle bigint;
    v_precio numeric;
    v_producto record;
    v_descripcion text;
    v_documentos jsonb := '[]'::jsonb;
begin
    perform set_config('search_path', 'public, escolar', true);

    select a.id_pe_alumno, a.id_pe_plan_estudio
    into v_id_alumno, v_id_plan
    from pe_inscripcion i
    join pe_alta a on a.id = i.id_pe_alta
    where i.id = p_id_pe_inscripcion;

    if not found then
        raise exception 'No se encontro la inscripcion %', p_id_pe_inscripcion;
    end if;

    select coalesce(id_cliente, -1)
    into v_id_cliente
    from pe_alumno
    where id = v_id_alumno;

    if coalesce(v_id_cliente, -1) < 0 then
        raise exception 'El Alumno no tiene relacionado a un Padre o Tutor';
    end if;

    select numero_recibos_anual
    into v_numero_recibos
    from pe_plan_parametros
    where id_pe_plan_estudio = v_id_plan;

    if v_numero_recibos is null or v_numero_recibos < 0 then
        raise exception 'El Plan de Estudio no tiene configurada la informacion de recibos anuales';
    end if;

    select count(id_inv_producto)
    into v_numero_conceptos
    from pe_plan_concepto
    where tipo = 3
      and id_pe_plan_estudio = v_id_plan;

    if v_numero_conceptos <= 0 then
        raise exception 'El Plan de Estudio no tiene configurados conceptos de Anualidad';
    end if;

    select max(id)
    into v_id_domicilio
    from cliente_domicilio
    where id_cliente = v_id_cliente;

    select concat_ws(E'\n',
        pe_plan_estudio.descripcion,
        pe_ciclo_escolar.descripcion,
        pe_periodo.descripcion,
        pe_grupo.descripcion,
        pe_salon.descripcion
    )
    into v_descripcion
    from pe_inscripcion
    join pe_alta on pe_alta.id = pe_inscripcion.id_pe_alta
    join pe_plan_estudio on pe_plan_estudio.id = pe_alta.id_pe_plan_estudio
    join pe_ciclo_escolar on pe_ciclo_escolar.id = pe_inscripcion.id_pe_ciclo_escolar
    left join pe_periodo on pe_periodo.id = pe_inscripcion.id_pe_periodo
    left join pe_grupo on pe_grupo.id = pe_inscripcion.id_pe_grupo
    left join pe_salon on pe_salon.id = pe_inscripcion.id_pe_salon
    where pe_inscripcion.id = p_id_pe_inscripcion;

    v_total_recibos := ceil(v_numero_recibos)::integer;

    for v_idx in reverse v_total_recibos..1 loop
        select sp_doc_venta_encabezado_insert(
            v_id_cliente,
            (select valor::integer from cfg_documento where id = 143),
            current_date,
            (select valor::integer from cfg_documento where id = 150),
            '',
            '',
            '',
            p_id_rh_empleado,
            v_id_domicilio
        ) into v_doc;

        if v_doc = -3 then
            raise exception 'Los folios estan fuera de Vigencia';
        end if;
        if v_doc <= 0 then
            raise exception 'Error al generar Recibos';
        end if;

        update doc_venta_encabezado
        set id_pe_alumno = v_id_alumno,
            id_pe_inscripcion = p_id_pe_inscripcion
        where id = v_doc;

        for v_producto in
            select p.id, p.descripcion
            from inv_producto p
            where p.id in (
                select pc.id_inv_producto
                from pe_plan_concepto pc
                where pc.tipo = 3
                  and pc.id_pe_plan_estudio = v_id_plan
            )
        loop
            select sp_precio_cliente(
                (select valor from cfg_documento where id = 28),
                (select valor from cfg_documento where id = 30),
                (select valor from cfg_documento where id = 3),
                (select codigo from inv_producto_codigo where id_inv_producto = v_producto.id limit 1)
            ) into v_precio;

            select sp_doc_venta_detalle_insert(v_doc, v_producto.id, 1, 0, v_precio * v_numero_recibos)
            into v_detalle;

            update doc_venta_detalle
            set descripcion = inv_producto.descripcion || E'\n' || coalesce(v_descripcion, '')
            from inv_producto
            where inv_producto.id = doc_venta_detalle.id_inv_producto
              and doc_venta_detalle.id = v_detalle;

            v_documentos := v_documentos || jsonb_build_array(jsonb_build_object(
                'id_doc_venta_encabezado', v_doc,
                'id_doc_venta_detalle', v_detalle,
                'id_inv_producto', v_producto.id,
                'factor', v_numero_recibos
            ));
        end loop;
    end loop;

    return jsonb_build_object(
        'tipo', 'colegiatura_anual',
        'id_pe_inscripcion', p_id_pe_inscripcion,
        'total', jsonb_array_length(v_documentos),
        'documentos', v_documentos
    );
end;
$function$;

-- Reversion:
-- drop function if exists escolar.genera_colegiatura_anual(bigint, bigint);
-- drop function if exists escolar.genera_colegiatura(bigint, bigint, integer, integer);
-- drop function if exists escolar.genera_inscripcion(bigint, bigint);
