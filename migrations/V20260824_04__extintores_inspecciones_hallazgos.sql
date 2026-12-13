-- =================================================================================================
-- Arcarius ERP - Extintores
-- Operacion de inspecciones NOM-002 y gestion de hallazgos.
-- Requiere: V20260806_01, V20260807_02 y V20260807_03.
-- =================================================================================================

begin;

alter table con_activo_extintor_hallazgo
    add column if not exists version integer not null default 1;

do $migration$
begin
    if not exists (
        select 1 from pg_constraint
         where conrelid = 'con_activo_extintor_hallazgo'::regclass
           and conname = 'ck_ext_hall_version'
    ) then
        alter table con_activo_extintor_hallazgo
            add constraint ck_ext_hall_version check (version > 0);
    end if;
end;
$migration$;

-- Evalua las reglas aplica_si de una pregunta contra la ficha del extintor.
create or replace function activo.con_activo_extintor_checklist_aplica(
    p_aplica_si jsonb,
    p_id_con_activo_extintor bigint
) returns boolean
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select exists (
        select 1
          from con_activo_extintor extintor
          join con_activo_extintor_agente agente
            on agente.id = extintor.id_con_activo_extintor_agente
          join con_activo_extintor_estatus estatus
            on estatus.id = extintor.id_con_activo_extintor_estatus
         where extintor.id = p_id_con_activo_extintor
           and (
               coalesce(p_aplica_si, '{}'::jsonb) = '{}'::jsonb
               or (
                   (not (p_aplica_si ? 'tiene_manometro')
                       or (p_aplica_si ->> 'tiene_manometro')::boolean = extintor.tiene_manometro)
                   and (not (p_aplica_si ? 'agente')
                       or p_aplica_si ->> 'agente' = agente.codigo)
                   and (not (p_aplica_si ? 'agentes')
                       or agente.codigo in (select jsonb_array_elements_text(p_aplica_si -> 'agentes')))
                   and (not (p_aplica_si ? 'tipo_presurizacion')
                       or p_aplica_si ->> 'tipo_presurizacion' = extintor.tipo_presurizacion)
                   and (not (p_aplica_si ? 'tipo_equipo')
                       or p_aplica_si ->> 'tipo_equipo' = extintor.tipo_equipo)
                   and (not (p_aplica_si ? 'estatus')
                       or p_aplica_si ->> 'estatus' = estatus.codigo)
               )
           )
    );
$function$;

comment on function activo.con_activo_extintor_checklist_aplica(jsonb, bigint) is
    'Evalua si una pregunta del checklist aplica a la ficha tecnica y estatus del extintor.';

-- Carga el checklist publicado aplicable y la informacion necesaria para una inspeccion movil.
create or replace function activo.con_activo_extintor_inspeccion_carga(
    p_id_con_activo bigint,
    p_tipo text default 'MENSUAL',
    p_periodo date default date_trunc('month', current_date)::date
) returns jsonb
language plpgsql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id_extintor bigint;
    v_id_checklist bigint;
    v_resultado jsonb;
begin
    if upper(coalesce(p_tipo, '')) not in ('MENSUAL', 'EXTRAORDINARIA', 'RECEPCION', 'REINSPECCION') then
        raise exception 'El tipo de inspeccion no es valido.';
    end if;

    select extintor.id
      into v_id_extintor
      from con_activo_extintor extintor
      join con_activo_extintor_estatus estatus
        on estatus.id = extintor.id_con_activo_extintor_estatus
     where extintor.id_con_activo = p_id_con_activo
       and estatus.permite_inspeccion;

    if not found then
        raise exception 'El activo no tiene un extintor disponible para inspeccion.';
    end if;

    select checklist.id
      into v_id_checklist
      from con_activo_extintor_checklist checklist
     where checklist.activo
       and checklist.estatus = 'PUBLICADO'
       and (checklist.vigencia_inicio is null or checklist.vigencia_inicio <= current_date)
       and (checklist.vigencia_fin is null or checklist.vigencia_fin >= current_date)
     order by checklist.oficial desc, checklist.version desc
     limit 1;

    if v_id_checklist is null then
        raise exception 'No existe un checklist publicado y vigente para realizar la inspeccion.';
    end if;

    select jsonb_build_object(
        'id_con_activo', activo_fijo.id,
        'id_con_activo_extintor', extintor.id,
        'activo', jsonb_build_object(
            'codigo', activo_fijo.codigo,
            'descripcion', activo_fijo.descripcion,
            'serie', activo_fijo.serie
        ),
        'agente', agente.descripcion,
        'estatus', estatus.descripcion,
        'ubicacion', ubicacion.descripcion,
        'tipo', upper(p_tipo),
        'periodo', date_trunc('month', p_periodo)::date,
        'ya_inspeccionado', exists (
            select 1 from con_activo_extintor_inspeccion inspeccion
             where inspeccion.id_con_activo_extintor = extintor.id
               and inspeccion.tipo = upper(p_tipo)
               and inspeccion.periodo = date_trunc('month', p_periodo)::date
               and inspeccion.estatus = 'CERRADA'
        ),
        'checklist', jsonb_build_object(
            'id', checklist.id,
            'codigo', checklist.codigo,
            'descripcion', checklist.descripcion,
            'version', checklist.version,
            'referencia_normativa', checklist.referencia_normativa
        ),
        'requiere_foto_falla', coalesce(configuracion.requiere_foto_falla, true),
        'opciones', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', detalle.id,
                'codigo', detalle.codigo_opcion,
                'pregunta', detalle.pregunta,
                'tipo_respuesta', detalle.tipo_respuesta,
                'permite_no_aplica', detalle.permite_no_aplica,
                'referencia_normativa', detalle.referencia_normativa,
                'requerido', detalle.requerido,
                'critico', detalle.critico,
                'requiere_evidencia_falla', detalle.requiere_evidencia_falla,
                'genera_hallazgo', detalle.genera_hallazgo,
                'bloquea_operacion', detalle.bloquea_operacion,
                'respuesta', 'NO_EVALUADO',
                'observaciones', '',
                'evidencia_referencia', ''
            ) order by detalle.orden)
              from con_activo_extintor_checklist_detalle detalle
             where detalle.id_con_activo_extintor_checklist = checklist.id
               and detalle.activo
               and activo.con_activo_extintor_checklist_aplica(detalle.aplica_si, extintor.id)
        ), '[]'::jsonb)
    )
      into v_resultado
      from con_activo_extintor extintor
      join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
      join con_activo_extintor_agente agente on agente.id = extintor.id_con_activo_extintor_agente
      join con_activo_extintor_estatus estatus on estatus.id = extintor.id_con_activo_extintor_estatus
      left join con_activo_extintor_ubicacion ubicacion on ubicacion.id = extintor.id_con_activo_extintor_ubicacion
      join con_activo_extintor_checklist checklist on checklist.id = v_id_checklist
      left join lateral (
          select * from con_activo_extintor_configuracion
           where activo order by id limit 1
      ) configuracion on true
     where extintor.id = v_id_extintor;

    return coalesce(v_resultado, '{}'::jsonb);
end;
$function$;

comment on function activo.con_activo_extintor_inspeccion_carga(bigint, text, date) is
    'Carga la ficha y checklist aplicable para capturar una inspeccion de extintor.';

-- Cierra una inspeccion, guarda sus respuestas, genera hallazgos y actualiza el estatus operativo.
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

-- Consulta hallazgos para su seguimiento operativo.
create or replace function activo.con_activo_extintor_hallazgos(
    p_id_con_activo bigint default null,
    p_incluir_cerrados boolean default false
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select jsonb_build_object(
        'dataSource', coalesce(jsonb_agg(jsonb_build_object(
            'id', hallazgo.id,
            'id_con_activo', activo_fijo.id,
            'codigo_activo', activo_fijo.codigo,
            'extintor', activo_fijo.descripcion,
            'codigo', hallazgo.codigo,
            'descripcion', hallazgo.descripcion,
            'severidad', hallazgo.severidad,
            'estatus', hallazgo.estatus,
            'fecha_deteccion', hallazgo.fecha_deteccion,
            'fecha_compromiso', hallazgo.fecha_compromiso,
            'id_rh_empleado_responsable', hallazgo.id_rh_empleado_responsable,
            'accion_correctiva', hallazgo.accion_correctiva,
            'fecha_resolucion', hallazgo.fecha_resolucion,
            'evidencia_resolucion', hallazgo.evidencia_resolucion,
            'id_con_activo_extintor_inspeccion', hallazgo.id_con_activo_extintor_inspeccion,
            'version', hallazgo.version
        ) order by
            case hallazgo.severidad when 'CRITICA' then 1 when 'ALTA' then 2 when 'MEDIA' then 3 else 4 end,
            hallazgo.fecha_deteccion desc), '[]'::jsonb),
        'total', count(*),
        'abiertos', count(*) filter (where hallazgo.estatus not in ('RESUELTO', 'CANCELADO'))
    )
      from con_activo_extintor_hallazgo hallazgo
      join con_activo_extintor extintor on extintor.id = hallazgo.id_con_activo_extintor
      join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
     where (p_id_con_activo is null or activo_fijo.id = p_id_con_activo)
       and (p_incluir_cerrados or hallazgo.estatus not in ('RESUELTO', 'CANCELADO'));
$function$;

comment on function activo.con_activo_extintor_hallazgos(bigint, boolean) is
    'Lista hallazgos de extintores para seguimiento y cierre de acciones correctivas.';

-- Crea o modifica un hallazgo manual mientras permanezca abierto.
create or replace function activo.con_activo_extintor_hallazgo_guardar(
    p_datos jsonb,
    p_id_rh_empleado bigint
) returns bigint
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id bigint := coalesce(nullif(p_datos ->> 'id', '')::bigint, 0);
    v_id_con_activo bigint := nullif(p_datos ->> 'id_con_activo', '')::bigint;
    v_id_extintor bigint;
    v_descripcion text := nullif(trim(p_datos ->> 'descripcion'), '');
    v_severidad text := upper(coalesce(nullif(trim(p_datos ->> 'severidad'), ''), 'MEDIA'));
    v_version integer := coalesce(nullif(p_datos ->> 'version', '')::integer, 1);
    v_version_actual integer;
begin
    if v_descripcion is null then
        raise exception 'La descripcion del hallazgo es requerida.';
    end if;
    if v_severidad not in ('BAJA', 'MEDIA', 'ALTA', 'CRITICA') then
        raise exception 'La severidad del hallazgo no es valida.';
    end if;

    select id into v_id_extintor from con_activo_extintor where id_con_activo = v_id_con_activo;
    if not found then
        raise exception 'El activo seleccionado no tiene una ficha de extintor.';
    end if;

    if v_id <= 0 then
        v_id := nextval(pg_get_serial_sequence('con_activo_extintor_hallazgo', 'id')::regclass);
        insert into con_activo_extintor_hallazgo
        (
            id, id_con_activo_extintor, codigo, descripcion, severidad, estatus,
            fecha_compromiso, id_rh_empleado_responsable, accion_correctiva,
            id_rh_empleado_registro
        )
        values
        (
            v_id, v_id_extintor, concat('EXT-H-M-', v_id), v_descripcion,
            v_severidad, 'ABIERTO', nullif(p_datos ->> 'fecha_compromiso', '')::date,
            nullif(p_datos ->> 'id_rh_empleado_responsable', '')::bigint,
            nullif(trim(p_datos ->> 'accion_correctiva'), ''), p_id_rh_empleado
        );
    else
        select version into v_version_actual
          from con_activo_extintor_hallazgo
         where id = v_id and estatus not in ('RESUELTO', 'CANCELADO')
         for update;
        if not found then
            raise exception 'El hallazgo no existe o ya se encuentra cerrado.';
        end if;
        if v_version_actual <> v_version then
            raise exception 'El hallazgo fue modificado por otro usuario. Recargue la informacion.';
        end if;

        update con_activo_extintor_hallazgo
           set descripcion = v_descripcion,
               severidad = v_severidad,
               fecha_compromiso = nullif(p_datos ->> 'fecha_compromiso', '')::date,
               id_rh_empleado_responsable = nullif(p_datos ->> 'id_rh_empleado_responsable', '')::bigint,
               accion_correctiva = nullif(trim(p_datos ->> 'accion_correctiva'), ''),
               estatus = case when nullif(p_datos ->> 'id_rh_empleado_responsable', '') is null
                              then 'ABIERTO' else 'ASIGNADO' end,
               version = version + 1,
               fecha_modificacion = current_timestamp,
               id_rh_empleado_modificacion = p_id_rh_empleado
         where id = v_id;
    end if;
    return v_id;
end;
$function$;

comment on function activo.con_activo_extintor_hallazgo_guardar(jsonb, bigint) is
    'Crea o modifica hallazgos manuales de extintores con control optimista.';

-- Documenta la accion correctiva y resuelve un hallazgo.
create or replace function activo.con_activo_extintor_hallazgo_resolver(
    p_id bigint,
    p_accion_correctiva text,
    p_evidencia_resolucion text,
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
begin
    if nullif(trim(p_accion_correctiva), '') is null then
        raise exception 'La accion correctiva es requerida para resolver el hallazgo.';
    end if;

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
           evidencia_resolucion = nullif(trim(p_evidencia_resolucion), ''),
           fecha_resolucion = current_timestamp,
           id_rh_empleado_resolucion = p_id_rh_empleado,
           version = version + 1,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = p_id_rh_empleado
     where id = p_id;

    return p_id;
end;
$function$;

comment on function activo.con_activo_extintor_hallazgo_resolver(bigint, text, text, integer, bigint) is
    'Resuelve un hallazgo documentando accion correctiva, evidencia y usuario responsable.';

commit;
