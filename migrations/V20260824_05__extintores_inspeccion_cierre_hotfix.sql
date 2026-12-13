-- Hotfix: guarda respuestas antes de cerrar e inmovilizar la inspeccion.
-- Requiere V20260824_04__extintores_inspecciones_hallazgos.sql.

begin;

create or replace function activo.con_activo_extintor_inspeccion_guardar(
    p_datos jsonb,
    p_id_rh_empleado bigint
) returns jsonb
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id_con_activo bigint := nullif(p_datos ->> 'id_con_activo', '')::bigint;
    v_id_extintor bigint;
    v_id_checklist bigint := nullif(p_datos ->> 'id_con_activo_extintor_checklist', '')::bigint;
    v_tipo text := upper(coalesce(nullif(trim(p_datos ->> 'tipo'), ''), 'MENSUAL'));
    v_periodo date := date_trunc('month', coalesce(nullif(p_datos ->> 'periodo', '')::date, current_date))::date;
    v_id_inspeccion bigint;
    v_resultado text;
    v_hallazgos integer := 0;
    v_requiere_foto boolean := true;
begin
    if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
        raise exception 'La informacion de la inspeccion es requerida.';
    end if;
    if jsonb_typeof(p_datos -> 'respuestas') <> 'array' then
        raise exception 'Las respuestas del checklist son requeridas.';
    end if;
    if v_tipo not in ('MENSUAL', 'EXTRAORDINARIA', 'RECEPCION', 'REINSPECCION') then
        raise exception 'El tipo de inspeccion no es valido.';
    end if;

    select extintor.id
      into v_id_extintor
      from con_activo_extintor extintor
      join con_activo_extintor_estatus estatus
        on estatus.id = extintor.id_con_activo_extintor_estatus
     where extintor.id_con_activo = v_id_con_activo
       and estatus.permite_inspeccion
     for update of extintor;

    if not found then
        raise exception 'El activo no tiene un extintor disponible para inspeccion.';
    end if;
    if not exists (
        select 1 from con_activo_extintor_checklist
         where id = v_id_checklist and activo and estatus = 'PUBLICADO'
    ) then
        raise exception 'El checklist seleccionado no existe o ya no esta publicado.';
    end if;
    if v_tipo = 'MENSUAL' and exists (
        select 1 from con_activo_extintor_inspeccion
         where id_con_activo_extintor = v_id_extintor
           and tipo = 'MENSUAL' and periodo = v_periodo and estatus = 'CERRADA'
    ) then
        raise exception 'El extintor ya cuenta con una inspeccion mensual cerrada para este periodo.';
    end if;

    if exists (
        select 1
          from con_activo_extintor_checklist_detalle detalle
          left join lateral (
              select respuesta.valor
                from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
               where nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint = detalle.id
               limit 1
          ) captura on true
         where detalle.id_con_activo_extintor_checklist = v_id_checklist
           and detalle.activo and detalle.requerido
           and activo.con_activo_extintor_checklist_aplica(detalle.aplica_si, v_id_extintor)
           and coalesce(captura.valor ->> 'respuesta', 'NO_EVALUADO') not in ('CUMPLE', 'NO_CUMPLE', 'NO_APLICA')
    ) then
        raise exception 'Debe responder todos los puntos obligatorios del checklist.';
    end if;

    if exists (
        select 1
          from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
          join con_activo_extintor_checklist_detalle detalle
            on detalle.id = nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint
         where detalle.id_con_activo_extintor_checklist <> v_id_checklist
    ) then
        raise exception 'La inspeccion contiene respuestas que no pertenecen al checklist seleccionado.';
    end if;

    if exists (
        select 1
          from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
          join con_activo_extintor_checklist_detalle detalle
            on detalle.id = nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint
         where respuesta.valor ->> 'respuesta' = 'NO_APLICA'
           and not detalle.permite_no_aplica
    ) then
        raise exception 'Una o mas preguntas obligatorias no permiten la respuesta No aplica.';
    end if;

    select coalesce(requiere_foto_falla, true)
      into v_requiere_foto
      from con_activo_extintor_configuracion
     where activo order by id limit 1;

    if v_requiere_foto and exists (
        select 1
          from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
          join con_activo_extintor_checklist_detalle detalle
            on detalle.id = nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint
         where respuesta.valor ->> 'respuesta' = 'NO_CUMPLE'
           and detalle.requiere_evidencia_falla
           and coalesce(nullif(trim(respuesta.valor ->> 'evidencia_referencia'), ''), '') = ''
    ) then
        raise exception 'Debe adjuntar evidencia en cada incumplimiento que la requiera.';
    end if;

    select case
               when count(*) filter (
                   where respuesta.valor ->> 'respuesta' = 'NO_CUMPLE'
                     and detalle.bloquea_operacion
               ) > 0 then 'NO_OPERATIVO'
               when count(*) filter (where respuesta.valor ->> 'respuesta' = 'NO_CUMPLE') > 0
                   then 'OBSERVADO'
               else 'OPERATIVO'
           end
      into v_resultado
      from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
      join con_activo_extintor_checklist_detalle detalle
        on detalle.id = nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint;

    insert into con_activo_extintor_inspeccion
    (
        id_con_activo_extintor, id_con_activo_extintor_checklist, tipo, periodo,
        fecha_programada, fecha_inicio, fecha_cierre, id_rh_empleado_inspector,
        estatus, resultado, qr_escaneado, latitud, longitud, precision_metros,
        observaciones, id_rh_empleado_registro
    )
    values
    (
        v_id_extintor, v_id_checklist, v_tipo, v_periodo,
        nullif(p_datos ->> 'fecha_programada', '')::date,
        current_timestamp, null, p_id_rh_empleado,
        'EN_PROCESO', 'PENDIENTE',
        coalesce(nullif(p_datos ->> 'qr_escaneado', '')::boolean, false),
        nullif(p_datos ->> 'latitud', '')::numeric,
        nullif(p_datos ->> 'longitud', '')::numeric,
        nullif(p_datos ->> 'precision_metros', '')::numeric,
        nullif(trim(p_datos ->> 'observaciones'), ''), p_id_rh_empleado
    )
    returning id into v_id_inspeccion;

    insert into con_activo_extintor_inspeccion_detalle
    (
        id_con_activo_extintor_inspeccion, id_con_activo_extintor_checklist_detalle,
        codigo_opcion, pregunta, referencia_normativa, respuesta, cumple,
        observaciones, evidencia_referencia, id_rh_empleado_registro
    )
    select v_id_inspeccion, detalle.id, detalle.codigo_opcion, detalle.pregunta,
           detalle.referencia_normativa, respuesta.valor ->> 'respuesta',
           case respuesta.valor ->> 'respuesta'
               when 'CUMPLE' then true when 'NO_CUMPLE' then false else null end,
           nullif(trim(respuesta.valor ->> 'observaciones'), ''),
           nullif(trim(respuesta.valor ->> 'evidencia_referencia'), ''),
           p_id_rh_empleado
      from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
      join con_activo_extintor_checklist_detalle detalle
        on detalle.id = nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint
     where detalle.id_con_activo_extintor_checklist = v_id_checklist
       and detalle.activo
       and activo.con_activo_extintor_checklist_aplica(detalle.aplica_si, v_id_extintor);

    insert into con_activo_extintor_hallazgo
    (
        id_con_activo_extintor, id_con_activo_extintor_inspeccion,
        id_con_activo_extintor_inspeccion_detalle, codigo, descripcion,
        severidad, estatus, fecha_compromiso, id_rh_empleado_responsable,
        id_rh_empleado_registro
    )
    select v_id_extintor, v_id_inspeccion, inspeccion_detalle.id,
           concat('EXT-H-', v_id_inspeccion, '-', inspeccion_detalle.id),
           concat(inspeccion_detalle.pregunta,
                  case when inspeccion_detalle.observaciones is null then ''
                       else ' Observacion: ' || inspeccion_detalle.observaciones end),
           case when checklist_detalle.bloquea_operacion then 'CRITICA'
                when checklist_detalle.critico then 'ALTA' else 'MEDIA' end,
           'ABIERTO', current_date + case when checklist_detalle.bloquea_operacion then 1 else 7 end,
           nullif(p_datos ->> 'id_rh_empleado_responsable', '')::bigint,
           p_id_rh_empleado
      from con_activo_extintor_inspeccion_detalle inspeccion_detalle
      join con_activo_extintor_checklist_detalle checklist_detalle
        on checklist_detalle.id = inspeccion_detalle.id_con_activo_extintor_checklist_detalle
     where inspeccion_detalle.id_con_activo_extintor_inspeccion = v_id_inspeccion
       and inspeccion_detalle.respuesta = 'NO_CUMPLE'
       and checklist_detalle.genera_hallazgo;

    get diagnostics v_hallazgos = row_count;

    -- Las respuestas deben existir antes de cerrar la inspeccion. El trigger de
    -- proteccion vuelve inmutable el detalle en cuanto el encabezado queda CERRADO.
    update con_activo_extintor_inspeccion
       set estatus = 'CERRADA',
           resultado = v_resultado,
           fecha_cierre = current_timestamp,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = p_id_rh_empleado
     where id = v_id_inspeccion;

    update con_activo_extintor
       set id_con_activo_extintor_estatus = coalesce((
               select id from con_activo_extintor_estatus
                where codigo = case
                    when exists (
                        select 1 from con_activo_extintor_hallazgo
                         where id_con_activo_extintor = v_id_extintor
                           and severidad = 'CRITICA'
                           and estatus not in ('RESUELTO', 'CANCELADO')
                    ) then 'FUERA_SERVICIO'
                    when exists (
                        select 1 from con_activo_extintor_hallazgo
                         where id_con_activo_extintor = v_id_extintor
                           and estatus not in ('RESUELTO', 'CANCELADO')
                    ) then 'OBSERVADO'
                    when v_resultado = 'NO_OPERATIVO' then 'FUERA_SERVICIO'
                    when v_resultado = 'OBSERVADO' then 'OBSERVADO'
                    else 'OPERATIVO' end
                  and activo limit 1
           ), id_con_activo_extintor_estatus),
           version = version + 1,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = p_id_rh_empleado
     where id = v_id_extintor;

    return jsonb_build_object(
        'id', v_id_inspeccion,
        'resultado', v_resultado,
        'hallazgos_generados', v_hallazgos
    );
end;
$function$;

comment on function activo.con_activo_extintor_inspeccion_guardar(jsonb, bigint) is
    'Guarda y cierra atomicamente una inspeccion, genera hallazgos y actualiza el estatus del extintor.';

commit;
