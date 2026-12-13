-- Migracion incremental: CRUD principal del catalogo de extintores.
-- Prerrequisito: V20260806_01__modulo_extintores.sql.
-- Compatibilidad: PostgreSQL 13 o superior.

begin;

-- Busca activos que aun no tienen ficha de extintor. En edicion permite incluir el activo actual.
create or replace function activo.con_activo_extintor_activos_disponibles(
    p_referencia text default '',
    p_id_con_activo_actual bigint default null,
    p_limite integer default 50
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', datos.id,
        'codigo', datos.codigo,
        'descripcion', datos.descripcion,
        'nombre', datos.nombre,
        'serie', datos.serie,
        'modelo', datos.modelo,
        'id_con_activo_estatus', datos.id_con_activo_estatus
    ) order by datos.descripcion, datos.codigo), '[]'::jsonb)
      from (
          select activo_fijo.id,
                 activo_fijo.codigo,
                 activo_fijo.descripcion,
                 activo_fijo.nombre,
                 activo_fijo.serie,
                 activo_fijo.modelo,
                 activo_fijo.id_con_activo_estatus
            from con_activo activo_fijo
           where (
               activo_fijo.id = p_id_con_activo_actual
               or not exists (
                   select 1
                     from con_activo_extintor extintor
                    where extintor.id_con_activo = activo_fijo.id
               )
           )
             and (
                 coalesce(trim(p_referencia), '') = ''
                 or concat_ws(' ', activo_fijo.codigo, activo_fijo.descripcion,
                                 activo_fijo.nombre, activo_fijo.serie, activo_fijo.modelo)
                    ilike '%' || trim(p_referencia) || '%'
             )
           order by activo_fijo.descripcion, activo_fijo.codigo
           limit least(greatest(coalesce(p_limite, 50), 1), 100)
      ) datos;
$function$;

comment on function activo.con_activo_extintor_activos_disponibles(text, bigint, integer) is
    'Busca activos fijos disponibles para crear una ficha de extintor.';

-- Guarda la ficha complementaria, sus clases de fuego y el historial de ubicacion en una sola transaccion.
create or replace function activo.con_activo_extintor_guardar(
    p_datos jsonb,
    p_id_rh_empleado bigint
) returns bigint
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id bigint := coalesce((p_datos ->> 'id')::bigint, 0);
    v_id_con_activo bigint := (p_datos ->> 'id_con_activo')::bigint;
    v_id_agente bigint := (p_datos ->> 'id_con_activo_extintor_agente')::bigint;
    v_id_estatus bigint := (p_datos ->> 'id_con_activo_extintor_estatus')::bigint;
    v_id_ubicacion bigint := nullif(p_datos ->> 'id_con_activo_extintor_ubicacion', '')::bigint;
    v_version integer := coalesce((p_datos ->> 'version')::integer, 1);
    v_version_actual integer;
    v_id_activo_actual bigint;
    v_ubicacion_actual bigint;
    v_estatus_baja_actual boolean := false;
    v_estatus_baja_nuevo boolean;
    v_motivo_retiro text := nullif(trim(p_datos ->> 'motivo_retiro'), '');
    v_qr_token uuid := nullif(p_datos ->> 'qr_token', '')::uuid;
begin
    if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
        raise exception 'La informacion del extintor es requerida.';
    end if;
    if coalesce(v_id_con_activo, 0) <= 0 then
        raise exception 'Debe seleccionar un activo fijo.';
    end if;
    if coalesce(v_id_agente, 0) <= 0 or coalesce(v_id_estatus, 0) <= 0 then
        raise exception 'El agente y el estatus son requeridos.';
    end if;
    if coalesce(nullif(p_datos ->> 'capacidad_nominal', '')::numeric, 0) <= 0 then
        raise exception 'La capacidad nominal debe ser mayor que cero.';
    end if;
    if coalesce(jsonb_typeof(p_datos -> 'clases_fuego'), '') <> 'array'
       or jsonb_array_length(p_datos -> 'clases_fuego') = 0 then
        raise exception 'Debe seleccionar al menos una clase de fuego.';
    end if;
    if not exists (select 1 from con_activo where id = v_id_con_activo) then
        raise exception 'El activo fijo seleccionado no existe.';
    end if;

    select estatus.es_baja
      into v_estatus_baja_nuevo
      from con_activo_extintor_estatus estatus
     where estatus.id = v_id_estatus
       and estatus.activo;
    if not found then
        raise exception 'El estatus seleccionado no existe o esta inactivo.';
    end if;

    if v_id <= 0 then
        if v_estatus_baja_nuevo then
            raise exception 'Un extintor nuevo no puede registrarse con baja definitiva.';
        end if;
        if v_qr_token is null then
            raise exception 'El token QR es requerido para registrar un extintor.';
        end if;
        if exists (select 1 from con_activo_extintor where id_con_activo = v_id_con_activo) then
            raise exception 'El activo fijo ya se encuentra relacionado con un extintor.';
        end if;

        insert into con_activo_extintor
        (
            id_con_activo, id_con_activo_extintor_agente, id_con_activo_extintor_estatus,
            id_con_activo_extintor_ubicacion, tipo_equipo, tipo_presurizacion,
            capacidad_nominal, unidad_capacidad, capacidad_extintora, tiene_manometro,
            peso_tara_kg, peso_cargado_kg, presion_nominal, unidad_presion,
            fecha_fabricacion, fecha_alta, fecha_instalacion, fecha_ultimo_mantenimiento,
            fecha_ultima_recarga, fecha_ultima_prueba_hidrostatica, vida_util_meses,
            fecha_limite_fabricante, qr_token, observaciones, id_rh_empleado_registro
        )
        values
        (
            v_id_con_activo, v_id_agente, v_id_estatus, v_id_ubicacion,
            coalesce(nullif(p_datos ->> 'tipo_equipo', ''), 'PORTATIL'),
            coalesce(nullif(p_datos ->> 'tipo_presurizacion', ''), 'PERMANENTE'),
            (p_datos ->> 'capacidad_nominal')::numeric,
            coalesce(nullif(p_datos ->> 'unidad_capacidad', ''), 'KG'),
            nullif(trim(p_datos ->> 'capacidad_extintora'), ''),
            coalesce((p_datos ->> 'tiene_manometro')::boolean, false),
            nullif(p_datos ->> 'peso_tara_kg', '')::numeric,
            nullif(p_datos ->> 'peso_cargado_kg', '')::numeric,
            nullif(p_datos ->> 'presion_nominal', '')::numeric,
            nullif(trim(p_datos ->> 'unidad_presion'), ''),
            nullif(p_datos ->> 'fecha_fabricacion', '')::date,
            coalesce(nullif(p_datos ->> 'fecha_alta', '')::date, current_date),
            nullif(p_datos ->> 'fecha_instalacion', '')::date,
            nullif(p_datos ->> 'fecha_ultimo_mantenimiento', '')::date,
            nullif(p_datos ->> 'fecha_ultima_recarga', '')::date,
            nullif(p_datos ->> 'fecha_ultima_prueba_hidrostatica', '')::date,
            nullif(p_datos ->> 'vida_util_meses', '')::integer,
            nullif(p_datos ->> 'fecha_limite_fabricante', '')::date,
            v_qr_token, nullif(trim(p_datos ->> 'observaciones'), ''), p_id_rh_empleado
        )
        returning id into v_id;
    else
        select extintor.id_con_activo,
               extintor.id_con_activo_extintor_ubicacion,
               extintor.version,
               estatus.es_baja
          into v_id_activo_actual, v_ubicacion_actual, v_version_actual, v_estatus_baja_actual
          from con_activo_extintor extintor
          join con_activo_extintor_estatus estatus
            on estatus.id = extintor.id_con_activo_extintor_estatus
         where extintor.id = v_id
         for update of extintor;

        if not found then
            raise exception 'El extintor solicitado no existe.';
        end if;
        if v_id_activo_actual <> v_id_con_activo then
            raise exception 'No se puede cambiar el activo fijo relacionado con un extintor existente.';
        end if;
        if v_version_actual <> v_version then
            raise exception 'El extintor fue modificado por otro usuario. Recargue la informacion antes de guardar.';
        end if;
        if v_estatus_baja_actual then
            raise exception 'Un extintor con baja definitiva no puede modificarse.';
        end if;
        if v_estatus_baja_nuevo and v_motivo_retiro is null then
            raise exception 'Debe indicar el motivo de la baja definitiva.';
        end if;

        update con_activo_extintor
           set id_con_activo_extintor_agente = v_id_agente,
               id_con_activo_extintor_estatus = v_id_estatus,
               id_con_activo_extintor_ubicacion = v_id_ubicacion,
               tipo_equipo = coalesce(nullif(p_datos ->> 'tipo_equipo', ''), 'PORTATIL'),
               tipo_presurizacion = coalesce(nullif(p_datos ->> 'tipo_presurizacion', ''), 'PERMANENTE'),
               capacidad_nominal = (p_datos ->> 'capacidad_nominal')::numeric,
               unidad_capacidad = coalesce(nullif(p_datos ->> 'unidad_capacidad', ''), 'KG'),
               capacidad_extintora = nullif(trim(p_datos ->> 'capacidad_extintora'), ''),
               tiene_manometro = coalesce((p_datos ->> 'tiene_manometro')::boolean, false),
               peso_tara_kg = nullif(p_datos ->> 'peso_tara_kg', '')::numeric,
               peso_cargado_kg = nullif(p_datos ->> 'peso_cargado_kg', '')::numeric,
               presion_nominal = nullif(p_datos ->> 'presion_nominal', '')::numeric,
               unidad_presion = nullif(trim(p_datos ->> 'unidad_presion'), ''),
               fecha_fabricacion = nullif(p_datos ->> 'fecha_fabricacion', '')::date,
               fecha_alta = coalesce(nullif(p_datos ->> 'fecha_alta', '')::date, fecha_alta),
               fecha_instalacion = nullif(p_datos ->> 'fecha_instalacion', '')::date,
               fecha_ultimo_mantenimiento = nullif(p_datos ->> 'fecha_ultimo_mantenimiento', '')::date,
               fecha_ultima_recarga = nullif(p_datos ->> 'fecha_ultima_recarga', '')::date,
               fecha_ultima_prueba_hidrostatica = nullif(p_datos ->> 'fecha_ultima_prueba_hidrostatica', '')::date,
               vida_util_meses = nullif(p_datos ->> 'vida_util_meses', '')::integer,
               fecha_limite_fabricante = nullif(p_datos ->> 'fecha_limite_fabricante', '')::date,
               fecha_retiro = case when v_estatus_baja_nuevo then current_date else fecha_retiro end,
               motivo_retiro = case when v_estatus_baja_nuevo then v_motivo_retiro else motivo_retiro end,
               qr_activo = case when v_estatus_baja_nuevo then false else qr_activo end,
               observaciones = nullif(trim(p_datos ->> 'observaciones'), ''),
               version = version + 1,
               fecha_modificacion = current_timestamp,
               id_rh_empleado_modificacion = p_id_rh_empleado
         where id = v_id;

        if v_estatus_baja_nuevo then
            insert into con_activo_extintor_eventualidad
                (id_con_activo_extintor, tipo, severidad, descripcion, accion_inmediata,
                 requiere_recarga, requiere_inspeccion, estatus, fecha_cierre,
                 id_rh_empleado_registro)
            values
                (v_id, 'OTRO', 'MEDIA', 'Baja definitiva: ' || v_motivo_retiro,
                 'Retiro del equipo del servicio', false, false, 'CERRADO',
                 current_timestamp, p_id_rh_empleado);
        end if;
    end if;

    delete from con_activo_extintor_clase
     where id_con_activo_extintor = v_id;

    insert into con_activo_extintor_clase
        (id_con_activo_extintor, id_con_activo_extintor_clase_fuego, id_rh_empleado_registro)
    select v_id, clases.id_clase, p_id_rh_empleado
      from (
          select distinct valor::bigint as id_clase
            from jsonb_array_elements_text(p_datos -> 'clases_fuego') valor
      ) clases;

    if v_id_activo_actual is null then
        if v_id_ubicacion is not null then
            insert into con_activo_extintor_ubicacion_historial
                (id_con_activo_extintor, id_con_activo_extintor_ubicacion,
                 vigente, motivo, id_rh_empleado_registro)
            values
                (v_id, v_id_ubicacion, true, 'Ubicacion inicial', p_id_rh_empleado);
        end if;
    elsif v_ubicacion_actual is distinct from v_id_ubicacion then
        update con_activo_extintor_ubicacion_historial
           set vigente = false,
               fecha_fin = current_timestamp
         where id_con_activo_extintor = v_id
           and vigente;

        if v_id_ubicacion is not null then
            insert into con_activo_extintor_ubicacion_historial
                (id_con_activo_extintor, id_con_activo_extintor_ubicacion,
                 vigente, motivo, id_rh_empleado_registro)
            values
                (v_id, v_id_ubicacion, true, 'Reubicacion desde ficha del extintor', p_id_rh_empleado);
        end if;
    end if;

    return v_id;
end;
$function$;

comment on function activo.con_activo_extintor_guardar(jsonb, bigint) is
    'Crea o actualiza la ficha del extintor con control optimista, clases e historial de ubicacion.';

commit;
