begin;

create schema if not exists activo;

-- Objetivo: reemplazar de forma controlada el token QR de un extintor y dejar inutilizable
-- cualquier etiqueta impresa con el token anterior.
create or replace function activo.con_activo_extintor_qr_regenerar(
    p_id_con_activo bigint,
    p_qr_token uuid,
    p_id_rh_empleado bigint,
    p_version integer
) returns jsonb
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_resultado jsonb;
begin
    if p_id_con_activo is null or p_id_con_activo <= 0 then
        raise exception 'El activo relacionado es requerido.';
    end if;

    if p_qr_token is null then
        raise exception 'El nuevo token QR es requerido.';
    end if;

    if p_version is null or p_version <= 0 then
        raise exception 'La version vigente del extintor es requerida.';
    end if;

    update con_activo_extintor extintor
       set qr_token = p_qr_token,
           qr_version = extintor.qr_version + 1,
           qr_activo = true,
           version = extintor.version + 1,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = p_id_rh_empleado
      from con_activo_extintor_estatus estatus
     where extintor.id_con_activo = p_id_con_activo
       and extintor.version = p_version
       and estatus.id = extintor.id_con_activo_extintor_estatus
       and not estatus.es_baja
    returning jsonb_build_object(
        'id_con_activo', extintor.id_con_activo,
        'qr_token', extintor.qr_token,
        'qr_version', extintor.qr_version,
        'qr_activo', extintor.qr_activo,
        'version', extintor.version
    ) into v_resultado;

    if v_resultado is null then
        if exists (
            select 1
              from con_activo_extintor extintor
              join con_activo_extintor_estatus estatus
                on estatus.id = extintor.id_con_activo_extintor_estatus
             where extintor.id_con_activo = p_id_con_activo
               and estatus.es_baja
        ) then
            raise exception 'No se puede regenerar el QR de un extintor dado de baja.';
        end if;

        if exists (
            select 1
              from con_activo_extintor
             where id_con_activo = p_id_con_activo
        ) then
            raise exception 'El registro fue modificado por otro usuario. Actualice la ficha antes de regenerar el QR.';
        end if;

        raise exception 'No se encontro el extintor solicitado.';
    end if;

    return v_resultado;
end;
$function$;

comment on function activo.con_activo_extintor_qr_regenerar(bigint, uuid, bigint, integer) is
    'Regenera el token QR con control optimista, auditoria y bloqueo para extintores dados de baja.';

commit;
