-- API de gastos y distribucion OT. Requiere V20260908_01.
-- Tablas de permisos verificadas en CtrGastosListados; tipo de Carta Porte 1046
-- verificado en CartaporteComponent. PostgreSQL 13+.
begin;
set local lock_timeout = '10s';
create schema if not exists contabilidad;

create function contabilidad.gasto_modo_edicion(p_estatus bigint)
returns boolean language sql stable as $$
    select coalesce(p_estatus = 1 or exists (
        select 1 from public.doc_estatus_tipo
        where id_doc_tipo = 1001 and id_doc_estatus = p_estatus and edicion
    ), false);
$$;

create function contabilidad.gasto_acceso(p_usuario bigint, p_gasto bigint)
returns boolean language sql stable as $$
    select exists (
        select 1 from public.con_gasto_encabezado g
        join public.rh_empleado_doc_estatus_visible v on v.id_doc_estatus = g.id_doc_estatus
        where g.id = p_gasto and v.id_rh_empleado = p_usuario and v.id_doc_tipo = 1001
    );
$$;

create function contabilidad.gasto_obtener(p_usuario bigint, p_gasto bigint)
returns jsonb language plpgsql stable as $$
declare v_dato jsonb;
begin
    if not contabilidad.gasto_acceso(p_usuario, p_gasto) then
        raise exception 'El gasto no existe o no tiene permiso para consultarlo.' using errcode = '42501';
    end if;
    select to_jsonb(g) || jsonb_build_object(
        'estatus', e.descripcion, 'empleado', concat_ws(' ', emp.nombre, emp.paterno, emp.materno),
        'proveedor', concat_ws(' ', p.nombre, p.paterno, p.materno), 'poliza', pol.descripcion,
        'moneda', m.descripcion, 'simbolo_moneda', m.simbolo, 'empresa', c.nombre,
        'ModoEdicion', contabilidad.gasto_modo_edicion(g.id_doc_estatus),
        'modoedicion', contabilidad.gasto_modo_edicion(g.id_doc_estatus))
    into v_dato
    from public.con_gasto_encabezado g
    left join public.doc_estatus e on e.id = g.id_doc_estatus
    left join public.rh_empleado emp on emp.id = g.id_rh_empleado
    left join public.proveedor p on p.id = g.id_proveedor
    left join public.con_poliza_encabezado pol on pol.id = g.id_con_poliza_encabezado
    left join public.fin_moneda m on m.id = g.id_fin_moneda
    left join public.conf_empresa c on c.id = g.id_conf_empresa
    where g.id = p_gasto;
    return v_dato;
end;
$$;

create function contabilidad.gasto_partidas_obtener(p_usuario bigint, p_gasto bigint)
returns jsonb language plpgsql stable as $$
declare v_datos jsonb;
begin
    if not contabilidad.gasto_acceso(p_usuario, p_gasto) then
        raise exception 'El gasto no existe o no tiene permiso para consultarlo.' using errcode = '42501';
    end if;
    select coalesce(jsonb_agg(datos order by id), '[]'::jsonb) into v_datos
    from (
        select d.id, to_jsonb(d) || jsonb_build_object('gasto', c.descripcion,
            'proveedor', concat_ws(' ', p.nombre, p.paterno, p.materno),
            'estatus', e.descripcion, 'cc', cc.descripcion, 'moneda', m.descripcion,
            'simbolo_moneda', m.simbolo,
            'importe_distribuido', coalesce((select sum(a.importe)
                from public.con_gasto_detalle_log_planifica a where a.id_con_gasto_detalle = d.id), 0)) as datos
        from public.con_gasto_detalle d
        left join public.con_gasto_catalogo c on c.id = d.id_con_gasto_catalogo
        left join public.proveedor p on p.id = d.id_proveedor
        left join public.doc_estatus e on e.id = d.id_doc_estatus
        left join public.cc_lista cc on cc.id = d.id_cc_lista
        left join public.fin_moneda m on m.id = d.id_fin_moneda
        where d.id_con_gasto_encabezado = p_gasto
    ) q;
    return v_datos;
end;
$$;

-- Permisos del documento de gasto y sus reglas de edicion. Las escrituras
-- bloquean encabezado y partida para no competir con un cambio de estatus.
create function contabilidad.gasto_partida_validar(p_usuario bigint, p_partida bigint, p_editar boolean)
returns bigint language plpgsql volatile as $$
declare v_gasto bigint; v_estatus bigint; v_estatus_partida bigint;
begin
    if p_editar then
        select g.id, g.id_doc_estatus, d.id_doc_estatus into v_gasto, v_estatus, v_estatus_partida
        from public.con_gasto_detalle d join public.con_gasto_encabezado g on g.id = d.id_con_gasto_encabezado
        where d.id = p_partida for update of g, d;
    else
        select g.id, g.id_doc_estatus, d.id_doc_estatus into v_gasto, v_estatus, v_estatus_partida
        from public.con_gasto_detalle d join public.con_gasto_encabezado g on g.id = d.id_con_gasto_encabezado
        where d.id = p_partida;
    end if;
    if v_gasto is null or not contabilidad.gasto_acceso(p_usuario, v_gasto) then
        raise exception 'La partida no existe o no tiene permiso sobre el gasto.' using errcode = '42501';
    end if;
    if p_editar and (not contabilidad.gasto_modo_edicion(v_estatus)
                    or not contabilidad.gasto_modo_edicion(v_estatus_partida)) then
        raise exception 'El estatus del gasto o de la partida no permite modificar su distribucion.' using errcode = '23514';
    end if;
    return v_gasto;
end;
$$;

-- Empresa de la OT segun su documento de venta o sucursal. No se deduce del
-- operador: puede prestar servicios para distintas empresas.
create function contabilidad.gasto_ot_compatible(p_usuario bigint, p_gasto bigint, p_ot bigint)
returns boolean language sql stable as $$
    select exists (
        select 1 from public.log_planifica ot
        join public.con_gasto_encabezado g on g.id = p_gasto
        left join public.doc_venta_encabezado venta on venta.id = ot.id_doc_venta_encabezado
        left join public.doc_tipo tipo on tipo.id = venta.id_doc_tipo
        left join public.conf_sucursal_domicilio origen on origen.id = ot.id_conf_sucursal_origen
        left join public.conf_sucursal so on so.id = origen.id_conf_sucursal
        left join public.conf_sucursal_domicilio destino on destino.id = ot.id_conf_sucursal_destino
        left join public.conf_sucursal sd on sd.id = destino.id_conf_sucursal
        where ot.id = p_ot
          and coalesce(tipo.id_conf_empresa, so.id_conf_empresa, sd.id_conf_empresa) = g.id_conf_empresa
          and exists (select 1 from public.rh_empleado_doc_estatus_visible v
              where v.id_rh_empleado = p_usuario and v.id_doc_tipo = 1046 and v.id_doc_estatus = ot.id_doc_estatus)
    );
$$;

create function contabilidad.gasto_ot_buscar(p_usuario bigint, p_partida bigint, p_referencia text)
returns jsonb language plpgsql volatile as $$
declare v_gasto bigint; v_datos jsonb;
begin
    v_gasto := contabilidad.gasto_partida_validar(p_usuario, p_partida, false);
    select coalesce(jsonb_agg(to_jsonb(q)), '[]'::jsonb) into v_datos from (
        select ot.id::text as id, ot.folio, ot.fecha, ot.remitente_nombre as origen,
               ot.destinatario_nombre as destino, ot.id_doc_venta_encabezado
        from public.log_planifica ot
        where contabilidad.gasto_ot_compatible(p_usuario, v_gasto, ot.id)
          and (coalesce(p_referencia, '') = '' or position(lower(p_referencia) in
              lower(concat_ws(' ', ot.id::text, ot.folio::text, ot.remitente_nombre, ot.destinatario_nombre))) > 0)
        order by ot.id desc limit 50
    ) q;
    return v_datos;
end;
$$;

create function contabilidad.gasto_ot_resumen(p_usuario bigint, p_partida bigint)
returns jsonb language plpgsql volatile as $$
declare v_gasto bigint; v_dato jsonb;
begin
    v_gasto := contabilidad.gasto_partida_validar(p_usuario, p_partida, false);
    select jsonb_build_object('id_con_gasto_detalle', d.id::text, 'importe', d.importe,
        'moneda', m.descripcion, 'id_fin_moneda', d.id_fin_moneda,
        'editable', contabilidad.gasto_modo_edicion(g.id_doc_estatus) and contabilidad.gasto_modo_edicion(d.id_doc_estatus),
        'distribuido', coalesce((select sum(a.importe) from public.con_gasto_detalle_log_planifica a where a.id_con_gasto_detalle = d.id), 0),
        'asignaciones', coalesce((select jsonb_agg(jsonb_build_object(
            'id', a.id::text, 'id_log_planifica', a.id_log_planifica::text,
            'folio', ot.folio, 'origen', ot.remitente_nombre, 'destino', ot.destinatario_nombre,
            'importe', a.importe, 'observaciones', a.observaciones) order by a.id)
            from public.con_gasto_detalle_log_planifica a
            join public.log_planifica ot on ot.id = a.id_log_planifica
            where a.id_con_gasto_detalle = d.id), '[]'::jsonb))
    into v_dato from public.con_gasto_detalle d
    join public.con_gasto_encabezado g on g.id = d.id_con_gasto_encabezado
    left join public.fin_moneda m on m.id = d.id_fin_moneda where d.id = p_partida;
    return v_dato || jsonb_build_object('disponible', (v_dato->>'importe')::numeric - (v_dato->>'distribuido')::numeric);
end;
$$;

create function contabilidad.gasto_ot_guardar(p_usuario bigint, p_partida bigint, p_id bigint,
    p_ot bigint, p_importe numeric, p_observaciones text)
returns jsonb language plpgsql volatile as $$
declare v_gasto bigint;
begin
    v_gasto := contabilidad.gasto_partida_validar(p_usuario, p_partida, true);
    if not contabilidad.gasto_ot_compatible(p_usuario, v_gasto, p_ot) then
        raise exception 'La OT no esta disponible: revise permisos y su documento de venta o sucursal de la misma empresa del gasto.' using errcode = '42501';
    end if;
    if p_importe is null or p_importe <= 0 or p_importe::text in ('NaN','Infinity','-Infinity')
       or p_importe <> round(p_importe, 6) then
        raise exception 'Capture un importe positivo con hasta seis decimales.' using errcode = '23514';
    end if;
    if p_id > 0 then
        update public.con_gasto_detalle_log_planifica set importe = p_importe,
            id_log_planifica = p_ot, observaciones = p_observaciones
        where id = p_id and id_con_gasto_detalle = p_partida;
        if not found then
            raise exception 'La asignacion no pertenece a esta partida o fue eliminada.' using errcode = '23514';
        end if;
    else
        insert into public.con_gasto_detalle_log_planifica(id_con_gasto_detalle, id_log_planifica, importe, observaciones)
        values (p_partida, p_ot, p_importe, p_observaciones);
    end if;
    return contabilidad.gasto_ot_resumen(p_usuario, p_partida);
end;
$$;

create function contabilidad.gasto_ot_eliminar(p_usuario bigint, p_partida bigint, p_id bigint)
returns jsonb language plpgsql volatile as $$
begin
    perform contabilidad.gasto_partida_validar(p_usuario, p_partida, true);
    delete from public.con_gasto_detalle_log_planifica where id = p_id and id_con_gasto_detalle = p_partida;
    if not found then
        raise exception 'La asignacion no pertenece a esta partida o fue eliminada.' using errcode = '23514';
    end if;
    return contabilidad.gasto_ot_resumen(p_usuario, p_partida);
end;
$$;

-- No alterar secuencias ni datos comerciales al instalar funciones de la API.
commit;
