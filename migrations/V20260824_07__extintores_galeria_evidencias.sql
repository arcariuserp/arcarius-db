-- =================================================================================================
-- Arcarius ERP - Extintores
-- Evidencias multiples y galeria del historial.
-- Requiere: V20260824_06__extintores_reinspecciones_seguimiento.sql.
-- Compatibilidad: conserva evidencia_referencia y evidencia_resolucion como primera imagen.
-- =================================================================================================

begin;

alter table con_activo_extintor_inspeccion_detalle
    add column if not exists evidencias jsonb not null default '[]'::jsonb;

alter table con_activo_extintor_hallazgo
    add column if not exists evidencias_resolucion jsonb not null default '[]'::jsonb;

do $migration$
begin
    if not exists (
        select 1 from pg_constraint
         where conrelid = 'con_activo_extintor_inspeccion_detalle'::regclass
           and conname = 'ck_ext_inspd_evidencias'
    ) then
        alter table con_activo_extintor_inspeccion_detalle
            add constraint ck_ext_inspd_evidencias check (
                jsonb_typeof(evidencias) = 'array'
                and jsonb_array_length(evidencias) <= 5
            );
    end if;

    if not exists (
        select 1 from pg_constraint
         where conrelid = 'con_activo_extintor_hallazgo'::regclass
           and conname = 'ck_ext_hall_evidencias_resolucion'
    ) then
        alter table con_activo_extintor_hallazgo
            add constraint ck_ext_hall_evidencias_resolucion check (
                jsonb_typeof(evidencias_resolucion) = 'array'
                and jsonb_array_length(evidencias_resolucion) <= 5
            );
    end if;
end;
$migration$;

-- Normaliza el contrato nuevo y el campo legado. Valida formato, tipo y tamano aproximado.
create or replace function activo.con_activo_extintor_normalizar_evidencias(
    p_evidencias jsonb,
    p_evidencia_legada text default null
) returns jsonb
language plpgsql
immutable
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_evidencias jsonb;
begin
    if p_evidencias is null or p_evidencias = 'null'::jsonb then
        v_evidencias := '[]'::jsonb;
    elsif jsonb_typeof(p_evidencias) <> 'array' then
        raise exception 'Las evidencias deben enviarse como una coleccion.';
    else
        v_evidencias := p_evidencias;
    end if;

    if jsonb_array_length(v_evidencias) = 0 and nullif(trim(p_evidencia_legada), '') is not null then
        return jsonb_build_array(trim(p_evidencia_legada));
    end if;

    if jsonb_array_length(v_evidencias) > 5 then
        raise exception 'Solo se permiten hasta 5 imagenes por evidencia.';
    end if;

    if exists (
        select 1
          from jsonb_array_elements(v_evidencias) evidencia(valor)
         where jsonb_typeof(evidencia.valor) <> 'string'
            or length(evidencia.valor #>> '{}') > 2800000
            or (evidencia.valor #>> '{}') !~ '^data:image/(jpeg|png|webp|gif);base64,[A-Za-z0-9+/=]+$'
    ) then
        raise exception 'Una o mas evidencias no son imagenes validas o exceden 2 MB.';
    end if;

    return v_evidencias;
end;
$function$;

comment on function activo.con_activo_extintor_normalizar_evidencias(jsonb, text) is
    'Normaliza y valida hasta cinco imagenes Base64, conservando compatibilidad con la evidencia legada.';

-- Guarda la inspeccion con hasta cinco evidencias por respuesta.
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
    v_respuesta jsonb;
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

    -- Valida todas las colecciones aun cuando la pregunta no requiera evidencia.
    for v_respuesta in select valor from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
    loop
        perform activo.con_activo_extintor_normalizar_evidencias(
            v_respuesta -> 'evidencias', v_respuesta ->> 'evidencia_referencia'
        );
    end loop;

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
           and jsonb_array_length(activo.con_activo_extintor_normalizar_evidencias(
               respuesta.valor -> 'evidencias', respuesta.valor ->> 'evidencia_referencia'
           )) = 0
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
        observaciones, evidencia_referencia, evidencias, id_rh_empleado_registro
    )
    select v_id_inspeccion, detalle.id, detalle.codigo_opcion, detalle.pregunta,
           detalle.referencia_normativa, respuesta.valor ->> 'respuesta',
           case respuesta.valor ->> 'respuesta'
               when 'CUMPLE' then true when 'NO_CUMPLE' then false else null end,
           nullif(trim(respuesta.valor ->> 'observaciones'), ''),
           nullif(evidencia.normalizadas ->> 0, ''), evidencia.normalizadas,
           p_id_rh_empleado
      from jsonb_array_elements(p_datos -> 'respuestas') respuesta(valor)
      join con_activo_extintor_checklist_detalle detalle
        on detalle.id = nullif(respuesta.valor ->> 'id_con_activo_extintor_checklist_detalle', '')::bigint
      cross join lateral (
          select activo.con_activo_extintor_normalizar_evidencias(
              respuesta.valor -> 'evidencias', respuesta.valor ->> 'evidencia_referencia'
          ) as normalizadas
      ) evidencia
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

    update con_activo_extintor_inspeccion
       set estatus = 'CERRADA', resultado = v_resultado,
           fecha_cierre = current_timestamp, fecha_modificacion = current_timestamp,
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
    'Guarda y cierra atomicamente una inspeccion con hasta cinco evidencias por respuesta.';

-- Nueva sobrecarga para resolver hallazgos con una coleccion de evidencias.
create or replace function activo.con_activo_extintor_hallazgo_resolver(
    p_id bigint,
    p_accion_correctiva text,
    p_evidencias_resolucion jsonb,
    p_version integer,
    p_id_rh_empleado bigint
) returns bigint
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_version integer;
    v_evidencias jsonb;
begin
    if nullif(trim(p_accion_correctiva), '') is null then
        raise exception 'La accion correctiva es requerida para resolver el hallazgo.';
    end if;

    v_evidencias := activo.con_activo_extintor_normalizar_evidencias(p_evidencias_resolucion, null);

    select version into v_version
      from con_activo_extintor_hallazgo
     where id = p_id and estatus not in ('RESUELTO', 'CANCELADO')
     for update;
    if not found then
        raise exception 'El hallazgo no existe o ya se encuentra cerrado.';
    end if;
    if v_version <> p_version then
        raise exception 'El hallazgo fue modificado por otro usuario. Recargue la informacion.';
    end if;

    update con_activo_extintor_hallazgo
       set estatus = 'RESUELTO',
           accion_correctiva = trim(p_accion_correctiva),
           evidencia_resolucion = nullif(v_evidencias ->> 0, ''),
           evidencias_resolucion = v_evidencias,
           fecha_resolucion = current_timestamp,
           id_rh_empleado_resolucion = p_id_rh_empleado,
           version = version + 1,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = p_id_rh_empleado
     where id = p_id;

    return p_id;
end;
$function$;

comment on function activo.con_activo_extintor_hallazgo_resolver(bigint, text, jsonb, integer, bigint) is
    'Resuelve un hallazgo documentando accion correctiva y hasta cinco imagenes de evidencia.';

-- Historial con colecciones de imagenes listas para la galeria web.
create or replace function activo.con_activo_extintor_historial(
    p_id_con_activo bigint,
    p_limite integer default 500
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    with extintor_objetivo as
    (
        select id from con_activo_extintor where id_con_activo = p_id_con_activo
    ), eventos as
    (
        select inspeccion.fecha_cierre as fecha,
               'INSPECCION'::text as categoria,
               inspeccion.tipo::text as tipo,
               concat('Inspeccion ', lower(inspeccion.tipo), ': ', inspeccion.resultado)::text as descripcion,
               inspeccion.estatus::text as estatus,
               inspeccion.id as id_referencia,
               jsonb_build_object(
                   'periodo', inspeccion.periodo,
                   'resultado', inspeccion.resultado,
                   'inspector', inspeccion.id_rh_empleado_inspector,
                   'qr_escaneado', inspeccion.qr_escaneado,
                   'evidencias', coalesce((
                       select jsonb_agg(jsonb_build_object(
                           'src', imagen.src,
                           'titulo', detalle.pregunta,
                           'tipo', 'INSPECCION'
                       ) order by detalle.id, imagen.orden)
                         from con_activo_extintor_inspeccion_detalle detalle
                         cross join lateral jsonb_array_elements_text(
                             case
                                 when jsonb_array_length(detalle.evidencias) > 0 then detalle.evidencias
                                 when nullif(trim(detalle.evidencia_referencia), '') is not null
                                     then jsonb_build_array(detalle.evidencia_referencia)
                                 else '[]'::jsonb
                             end
                         ) with ordinality imagen(src, orden)
                        where detalle.id_con_activo_extintor_inspeccion = inspeccion.id
                   ), '[]'::jsonb)
               ) as detalle
          from con_activo_extintor_inspeccion inspeccion
         where inspeccion.id_con_activo_extintor = (select id from extintor_objetivo)
           and inspeccion.estatus in ('CERRADA', 'CANCELADA')

        union all

        select servicio.fecha_servicio::timestamp with time zone, 'SERVICIO', servicio.tipo,
               concat('Servicio ', lower(replace(servicio.tipo, '_', ' ')), ': ', servicio.resultado),
               servicio.estatus, servicio.id,
               jsonb_build_object(
                   'id_proveedor', servicio.id_proveedor,
                   'prestador', coalesce(servicio.prestador_nombre,
                       nullif(trim(concat_ws(' ', proveedor.nombre, proveedor.paterno, proveedor.materno)), '')),
                   'prestador_rfc', coalesce(servicio.prestador_rfc, proveedor.rfc),
                   'numero_dictamen', servicio.numero_dictamen,
                   'vigencia_dictamen', servicio.vigencia_dictamen,
                   'prestador_verificado_nom_154', servicio.prestador_verificado_nom_154,
                   'resultado', servicio.resultado,
                   'costo', servicio.costo,
                   'certificado_referencia', servicio.certificado_referencia,
                   'evidencias', '[]'::jsonb
               )
          from con_activo_extintor_servicio servicio
          left join proveedor on proveedor.id = servicio.id_proveedor
         where servicio.id_con_activo_extintor = (select id from extintor_objetivo)

        union all

        select eventualidad.fecha_evento, 'EVENTUALIDAD', eventualidad.tipo,
               eventualidad.descripcion, eventualidad.estatus, eventualidad.id,
               jsonb_build_object(
                   'severidad', eventualidad.severidad,
                   'accion_inmediata', eventualidad.accion_inmediata,
                   'requiere_recarga', eventualidad.requiere_recarga,
                   'requiere_inspeccion', eventualidad.requiere_inspeccion,
                   'evidencias', '[]'::jsonb
               )
          from con_activo_extintor_eventualidad eventualidad
         where eventualidad.id_con_activo_extintor = (select id from extintor_objetivo)

        union all

        select movimiento.fecha_inicio, 'MOVIMIENTO', movimiento.tipo,
               coalesce(movimiento.observaciones, concat('Movimiento ', lower(movimiento.tipo))),
               case when movimiento.fecha_fin is null then 'VIGENTE' else 'CERRADO' end,
               movimiento.id,
               jsonb_build_object(
                   'ubicacion_origen', origen.descripcion,
                   'ubicacion_destino', destino.descripcion,
                   'fecha_fin', movimiento.fecha_fin,
                   'id_extintor_relacionado', movimiento.id_con_activo_extintor_relacionado,
                   'evidencias', '[]'::jsonb
               )
          from con_activo_extintor_movimiento movimiento
          left join con_activo_extintor_ubicacion origen on origen.id = movimiento.id_ubicacion_origen
          left join con_activo_extintor_ubicacion destino on destino.id = movimiento.id_ubicacion_destino
         where movimiento.id_con_activo_extintor = (select id from extintor_objetivo)

        union all

        select hallazgo.fecha_deteccion, 'HALLAZGO', hallazgo.severidad,
               hallazgo.descripcion, hallazgo.estatus, hallazgo.id,
               jsonb_build_object(
                   'codigo', hallazgo.codigo,
                   'fecha_compromiso', hallazgo.fecha_compromiso,
                   'accion_correctiva', hallazgo.accion_correctiva,
                   'fecha_resolucion', hallazgo.fecha_resolucion,
                   'evidencias', coalesce((
                       select jsonb_agg(jsonb_build_object(
                           'src', imagen.src,
                           'titulo', concat('Evidencia de resolucion ', hallazgo.codigo),
                           'tipo', 'HALLAZGO'
                       ) order by imagen.orden)
                         from jsonb_array_elements_text(
                             case
                                 when jsonb_array_length(hallazgo.evidencias_resolucion) > 0
                                     then hallazgo.evidencias_resolucion
                                 when nullif(trim(hallazgo.evidencia_resolucion), '') is not null
                                     then jsonb_build_array(hallazgo.evidencia_resolucion)
                                 else '[]'::jsonb
                             end
                         ) with ordinality imagen(src, orden)
                   ), '[]'::jsonb)
               )
          from con_activo_extintor_hallazgo hallazgo
         where hallazgo.id_con_activo_extintor = (select id from extintor_objetivo)
    )
    select coalesce(jsonb_agg(to_jsonb(historial) order by historial.fecha desc), '[]'::jsonb)
      from (
          select * from eventos
           where fecha is not null
           order by fecha desc
           limit least(greatest(coalesce(p_limite, 500), 1), 2000)
      ) historial;
$function$;

comment on function activo.con_activo_extintor_historial(bigint, integer) is
    'Linea de tiempo con galerias de evidencias de inspecciones y resoluciones de hallazgos.';

commit;
