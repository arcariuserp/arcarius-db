-- CTEC: integridad, versionado y deteccion de cambios para cotizaciones tecnicas.
-- Identificador del desarrollo: CTEC.
-- Prerrequisito: V20260821_01__ctec_cotizaciones_tecnicas_modelo.sql.
-- Compatibilidad: PostgreSQL 13 o superior.

begin;

-- El esquema ventas concentra las funciones del modulo. Las tablas CTEC se
-- mantienen exclusivamente en public.
create schema if not exists ventas;

-- Solo permite crear propuestas para tipos de documento habilitados por cliente.
create function ventas.ctec_doc_venta_propuesta_tipo_validar()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    if tg_op = 'UPDATE'
       and old.id_doc_venta_encabezado is distinct from new.id_doc_venta_encabezado then
        raise exception 'No se puede reasignar una propuesta tecnica a otro documento.';
    end if;

    if not exists (
        select 1
          from doc_venta_encabezado encabezado
          join doc_venta_propuesta_doc_tipo configuracion
            on configuracion.id_doc_tipo = encabezado.id_doc_tipo
           and configuracion.activo
         where encabezado.id = new.id_doc_venta_encabezado
    ) then
        raise exception
            'El tipo de documento no esta habilitado para propuestas tecnicas.';
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_tipo_validar
before insert or update of id_doc_venta_encabezado
on doc_venta_propuesta
for each row
execute function ventas.ctec_doc_venta_propuesta_tipo_validar();

-- Garantiza que la configuracion tecnica solo use partidas del mismo documento.
create function ventas.ctec_doc_venta_detalle_propuesta_validar()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    if not exists (
        select 1
          from doc_venta_propuesta propuesta
          join doc_venta_detalle detalle
            on detalle.id = new.id_doc_venta_detalle
         where propuesta.id = new.id_doc_venta_propuesta
           and propuesta.id_doc_venta_encabezado = detalle.id_doc_venta_encabezado
    ) then
        raise exception
            'La partida no pertenece al documento de venta de la propuesta tecnica.';
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_detalle_propuesta_validar
before insert or update of id_doc_venta_propuesta, id_doc_venta_detalle
on doc_venta_detalle_propuesta
for each row
execute function ventas.ctec_doc_venta_detalle_propuesta_validar();

-- Garantiza que partida y version opcionales pertenezcan a la misma propuesta.
create function ventas.ctec_doc_venta_propuesta_archivo_validar()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    if new.id_doc_venta_detalle is not null
       and not exists (
           select 1
             from doc_venta_propuesta propuesta
             join doc_venta_detalle detalle
               on detalle.id = new.id_doc_venta_detalle
            where propuesta.id = new.id_doc_venta_propuesta
              and propuesta.id_doc_venta_encabezado = detalle.id_doc_venta_encabezado
       ) then
        raise exception
            'El archivo referencia una partida ajena a la propuesta tecnica.';
    end if;

    if new.id_doc_venta_propuesta_version is not null
       and not exists (
           select 1
             from doc_venta_propuesta_version version_emitida
            where version_emitida.id = new.id_doc_venta_propuesta_version
              and version_emitida.id_doc_venta_propuesta = new.id_doc_venta_propuesta
       ) then
        raise exception
            'El archivo referencia una version ajena a la propuesta tecnica.';
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_archivo_validar
before insert or update of id_doc_venta_propuesta, id_doc_venta_detalle,
    id_doc_venta_propuesta_version
on doc_venta_propuesta_archivo
for each row
execute function ventas.ctec_doc_venta_propuesta_archivo_validar();

-- Las revisiones se emiten en orden continuo: Rev. 00, Rev. 01, Rev. 02, etc.
create function ventas.ctec_doc_venta_propuesta_version_validar()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
    v_revision_esperada integer;
begin
    perform 1
      from doc_venta_propuesta
     where id = new.id_doc_venta_propuesta
     for update;

    if not found then
        raise exception 'La propuesta tecnica indicada no existe.';
    end if;

    select coalesce(max(version_emitida.revision), -1) + 1
      into v_revision_esperada
      from doc_venta_propuesta_version version_emitida
     where version_emitida.id_doc_venta_propuesta = new.id_doc_venta_propuesta;

    if new.revision <> v_revision_esperada then
        raise exception
            'La revision esperada es Rev. %.', lpad(v_revision_esperada::text, 2, '0');
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_version_validar
before insert on doc_venta_propuesta_version
for each row
execute function ventas.ctec_doc_venta_propuesta_version_validar();

create function ventas.ctec_doc_venta_propuesta_version_actualizar()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    update doc_venta_propuesta
       set revision_actual = new.revision,
           fecha_emision = new.fecha_emision,
           requiere_nueva_revision = false,
           version = version + 1,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = new.id_rh_empleado_emision
     where id = new.id_doc_venta_propuesta;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_version_actualizar
after insert on doc_venta_propuesta_version
for each row
execute function ventas.ctec_doc_venta_propuesta_version_actualizar();

-- Una version y su bitacora no se corrigen: cualquier dato posterior se agrega
-- como nueva revision o como un nuevo registro de envio.
create function ventas.ctec_impedir_mutacion_inmutable()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    raise exception 'Los registros emitidos CTEC son inmutables.';
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_version_inmutable
before update or delete on doc_venta_propuesta_version
for each row
execute function ventas.ctec_impedir_mutacion_inmutable();

create trigger trg_ctec_doc_venta_propuesta_version_envio_inmutable
before update or delete on doc_venta_propuesta_version_envio
for each row
execute function ventas.ctec_impedir_mutacion_inmutable();

create function ventas.ctec_doc_venta_propuesta_archivo_inmutable()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    if old.id_doc_venta_propuesta_version is not null
       or old.tipo = 'PDF_EMITIDO' then
        -- ON DELETE SET NULL puede retirar solamente la liga a una partida que
        -- ya no existe; el binario y los metadatos emitidos no cambian.
        if tg_op = 'UPDATE'
           and old.id_doc_venta_detalle is not null
           and new.id_doc_venta_detalle is null
           and (to_jsonb(old) - 'id_doc_venta_detalle') =
               (to_jsonb(new) - 'id_doc_venta_detalle') then
            return new;
        end if;

        raise exception 'Los archivos de una version emitida CTEC son inmutables.';
    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_archivo_inmutable
before update or delete on doc_venta_propuesta_archivo
for each row
execute function ventas.ctec_doc_venta_propuesta_archivo_inmutable();

-- Cambios economicos o descriptivos en partidas emitidas requieren revision.
create function ventas.ctec_doc_venta_detalle_marcar_revision()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
    v_id_doc_venta_encabezado bigint;
begin
    v_id_doc_venta_encabezado := case
        when tg_op = 'DELETE' then old.id_doc_venta_encabezado
        else new.id_doc_venta_encabezado
    end;

    update doc_venta_propuesta propuesta
       set requiere_nueva_revision = true
     where propuesta.id_doc_venta_encabezado = v_id_doc_venta_encabezado
       and not propuesta.requiere_nueva_revision
       and exists (
           select 1
             from doc_venta_propuesta_version version_emitida
            where version_emitida.id_doc_venta_propuesta = propuesta.id
       );

    if tg_op = 'UPDATE'
       and old.id_doc_venta_encabezado is distinct from new.id_doc_venta_encabezado then
        update doc_venta_propuesta propuesta
           set requiere_nueva_revision = true
         where propuesta.id_doc_venta_encabezado = old.id_doc_venta_encabezado
           and not propuesta.requiere_nueva_revision
           and exists (
               select 1
                 from doc_venta_propuesta_version version_emitida
                where version_emitida.id_doc_venta_propuesta = propuesta.id
           );
    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_detalle_insert_revision
after insert on doc_venta_detalle
for each row
execute function ventas.ctec_doc_venta_detalle_marcar_revision();

create trigger trg_ctec_doc_venta_detalle_update_revision
after update of id_doc_venta_encabezado, id_inv_producto, cantidad, descuento,
    precio, importe, codigo, observaciones, descripcion, descuento_general,
    tc, eliminar, id_fin_moneda, partida
on doc_venta_detalle
for each row
when (old.* is distinct from new.*)
execute function ventas.ctec_doc_venta_detalle_marcar_revision();

create trigger trg_ctec_doc_venta_detalle_delete_revision
after delete on doc_venta_detalle
for each row
execute function ventas.ctec_doc_venta_detalle_marcar_revision();

-- Cambios a los datos comerciales impresos tambien invalidan la revision actual.
-- id_doc_estatus se excluye deliberadamente: el estatus pertenece al flujo
-- existente de Documento y no forma parte del versionado CTEC.
create function ventas.ctec_doc_venta_encabezado_marcar_revision()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    update doc_venta_propuesta propuesta
       set requiere_nueva_revision = true
     where propuesta.id_doc_venta_encabezado = new.id
       and not propuesta.requiere_nueva_revision
       and exists (
           select 1
             from doc_venta_propuesta_version version_emitida
            where version_emitida.id_doc_venta_propuesta = propuesta.id
       );

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_encabezado_update_revision
after update of id_cliente, id_doc_tipo, fecha, dias, observaciones, domicilio,
    referencia, folio, id_rh_empleado, id_cliente_sucursal,
    id_cliente_domicilio, id_fin_moneda, tc_general, ordencompra, id_doc_cobro,
    terminopago, observacion_a, observacion_b, id_cliente_contacto,
    id_crm_proyecto, id_crm_contacto, fecha_entrega, id_crm_oportunidad, correo
on doc_venta_encabezado
for each row
when (old.* is distinct from new.*)
execute function ventas.ctec_doc_venta_encabezado_marcar_revision();

-- Los impuestos son parte de la propuesta economica aunque vivan en una tabla
-- separada del detalle de venta.
create function ventas.ctec_doc_venta_detalle_impuesto_marcar_revision()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
    v_id_doc_venta_detalle bigint;
    v_id_doc_venta_encabezado bigint;
begin
    v_id_doc_venta_detalle := case
        when tg_op = 'DELETE' then old.id_doc_venta_detalle
        else new.id_doc_venta_detalle
    end;

    select detalle.id_doc_venta_encabezado
      into v_id_doc_venta_encabezado
      from doc_venta_detalle detalle
     where detalle.id = v_id_doc_venta_detalle;

    update doc_venta_propuesta propuesta
       set requiere_nueva_revision = true
     where propuesta.id_doc_venta_encabezado = v_id_doc_venta_encabezado
       and not propuesta.requiere_nueva_revision
       and exists (
           select 1
             from doc_venta_propuesta_version version_emitida
            where version_emitida.id_doc_venta_propuesta = propuesta.id
       );

    if tg_op = 'DELETE' then
        return old;
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_detalle_impuesto_revision
after insert or update or delete on doc_venta_detalle_impuesto
for each row
execute function ventas.ctec_doc_venta_detalle_impuesto_marcar_revision();

-- Los cambios al encabezado editable de la propuesta tambien requieren revision.
create function ventas.ctec_doc_venta_propuesta_marcar_revision()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
begin
    if row(
        old.id_doc_venta_propuesta_plantilla, old.tipo, old.titulo, old.asunto,
        old.fecha_vigencia, old.id_rh_empleado_responsable, old.observaciones
    ) is distinct from row(
        new.id_doc_venta_propuesta_plantilla, new.tipo, new.titulo, new.asunto,
        new.fecha_vigencia, new.id_rh_empleado_responsable, new.observaciones
    ) and exists (
        select 1
          from doc_venta_propuesta_version version_emitida
         where version_emitida.id_doc_venta_propuesta = new.id
    ) then
        new.requiere_nueva_revision := true;
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_marcar_revision
before update of id_doc_venta_propuesta_plantilla, tipo, titulo, asunto,
    fecha_vigencia, id_rh_empleado_responsable, observaciones
on doc_venta_propuesta
for each row
execute function ventas.ctec_doc_venta_propuesta_marcar_revision();

-- Marca cambios en las entidades de composicion de una propuesta ya emitida.
create function ventas.ctec_doc_venta_propuesta_hijo_marcar_revision()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
    v_registro jsonb;
    v_id_doc_venta_propuesta bigint;
begin
    v_registro := case
        when tg_op = 'DELETE' then to_jsonb(old)
        else to_jsonb(new)
    end;

    if tg_op = 'UPDATE' and to_jsonb(old) = to_jsonb(new) then
        return new;
    end if;

    if tg_table_name = 'doc_venta_propuesta_archivo'
       and v_registro ->> 'tipo' = 'PDF_EMITIDO' then
        if tg_op = 'DELETE' then
            return old;
        end if;

        return new;
    end if;

    v_id_doc_venta_propuesta :=
        (v_registro ->> 'id_doc_venta_propuesta')::bigint;

    update doc_venta_propuesta propuesta
       set requiere_nueva_revision = true
     where propuesta.id = v_id_doc_venta_propuesta
       and not propuesta.requiere_nueva_revision
       and exists (
           select 1
             from doc_venta_propuesta_version version_emitida
            where version_emitida.id_doc_venta_propuesta = propuesta.id
       );

    if tg_op = 'DELETE' then
        return old;
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_seccion_revision
after insert or update or delete on doc_venta_propuesta_seccion
for each row
execute function ventas.ctec_doc_venta_propuesta_hijo_marcar_revision();

create trigger trg_ctec_doc_venta_detalle_propuesta_revision
after insert or update or delete on doc_venta_detalle_propuesta
for each row
execute function ventas.ctec_doc_venta_propuesta_hijo_marcar_revision();

create trigger trg_ctec_doc_venta_propuesta_pago_revision
after insert or update or delete on doc_venta_propuesta_condicion_pago
for each row
execute function ventas.ctec_doc_venta_propuesta_hijo_marcar_revision();

create trigger trg_ctec_doc_venta_propuesta_archivo_revision
after insert or update or delete on doc_venta_propuesta_archivo
for each row
execute function ventas.ctec_doc_venta_propuesta_hijo_marcar_revision();

create function ventas.ctec_doc_venta_propuesta_especificacion_marcar_revision()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $function$
declare
    v_id_doc_venta_detalle_propuesta bigint;
    v_id_doc_venta_propuesta bigint;
begin
    v_id_doc_venta_detalle_propuesta := case
        when tg_op = 'DELETE' then old.id_doc_venta_detalle_propuesta
        else new.id_doc_venta_detalle_propuesta
    end;

    select detalle_propuesta.id_doc_venta_propuesta
      into v_id_doc_venta_propuesta
      from doc_venta_detalle_propuesta detalle_propuesta
     where detalle_propuesta.id = v_id_doc_venta_detalle_propuesta;

    update doc_venta_propuesta propuesta
       set requiere_nueva_revision = true
     where propuesta.id = v_id_doc_venta_propuesta
       and not propuesta.requiere_nueva_revision
       and exists (
           select 1
             from doc_venta_propuesta_version version_emitida
            where version_emitida.id_doc_venta_propuesta = propuesta.id
       );

    if tg_op = 'DELETE' then
        return old;
    end if;

    return new;
end;
$function$;

create trigger trg_ctec_doc_venta_propuesta_especificacion_revision
after insert or update or delete on doc_venta_detalle_propuesta_especificacion
for each row
execute function ventas.ctec_doc_venta_propuesta_especificacion_marcar_revision();

-- Validacion reutilizable por API antes de emitir. En modo importe, la API debe
-- comparar la suma contra el total vigente calculado del documento de venta.
create function ventas.ctec_doc_venta_propuesta_pago_valido(
    p_id_doc_venta_propuesta bigint
) returns boolean
language sql
stable
security invoker
set search_path = public, pg_temp
as $function$
    select case
        when count(*) = 0 then true
        when count(porcentaje) = count(*) then
            sum(porcentaje) = 100.0000
        when count(importe) = count(*) then true
        else false
    end
      from doc_venta_propuesta_condicion_pago
     where id_doc_venta_propuesta = p_id_doc_venta_propuesta;
$function$;

comment on function ventas.ctec_doc_venta_propuesta_pago_valido(bigint) is
    'CTEC: valida un solo modo de pago y total de 100% cuando aplica porcentaje.';
comment on trigger trg_ctec_doc_venta_detalle_update_revision on doc_venta_detalle is
    'CTEC: marca revision requerida cuando cambia una partida de una propuesta emitida.';

commit;
