-- =================================================================================================
-- Arcarius ERP - Extintores
-- Catalogo jerarquico de ubicaciones: consulta, alta, modificacion y cambio de estatus.
-- Todas las funciones de negocio se publican en el schema activo.
-- Requiere: V20260806_01__modulo_extintores.sql
-- =================================================================================================

begin;

alter table con_activo_extintor_ubicacion
    add column if not exists version integer not null default 1;

do $migration$
begin
    if not exists (
        select 1
          from pg_constraint
         where conname = 'ck_ext_ubicacion_version'
           and conrelid = 'con_activo_extintor_ubicacion'::regclass
    ) then
        alter table con_activo_extintor_ubicacion
            add constraint ck_ext_ubicacion_version check (version > 0);
    end if;
end;
$migration$;

create index if not exists ix_ext_ubicacion_padre_activo
    on con_activo_extintor_ubicacion(id_padre, activo);

-- Lista el catalogo con informacion jerarquica y uso operativo actual.
create or replace function activo.con_activo_extintor_ubicaciones(
    p_referencia text default '',
    p_incluir_inactivas boolean default true
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    with ubicaciones as (
        select ubicacion.id,
               ubicacion.id_padre,
               padre.codigo as codigo_padre,
               padre.descripcion as descripcion_padre,
               ubicacion.codigo,
               ubicacion.descripcion,
               ubicacion.tipo,
               ubicacion.riesgo_incendio,
               ubicacion.superficie_m2,
               ubicacion.referencia,
               ubicacion.nivel,
               ubicacion.posicion_x,
               ubicacion.posicion_y,
               ubicacion.plano_referencia,
               ubicacion.activo,
               ubicacion.version,
               ubicacion.fecha_registro,
               ubicacion.fecha_modificacion,
               (
                   select count(*)
                     from con_activo_extintor extintor
                     join con_activo_extintor_estatus estatus
                       on estatus.id = extintor.id_con_activo_extintor_estatus
                    where extintor.id_con_activo_extintor_ubicacion = ubicacion.id
                      and not estatus.es_baja
               )::integer as extintores_asignados,
               (
                   select count(*)
                     from con_activo_extintor_ubicacion hija
                    where hija.id_padre = ubicacion.id
                      and hija.activo
               )::integer as ubicaciones_hijas
          from con_activo_extintor_ubicacion ubicacion
          left join con_activo_extintor_ubicacion padre
            on padre.id = ubicacion.id_padre
         where (p_incluir_inactivas or ubicacion.activo)
           and (
               coalesce(trim(p_referencia), '') = ''
               or ubicacion.codigo ilike '%' || trim(p_referencia) || '%'
               or ubicacion.descripcion ilike '%' || trim(p_referencia) || '%'
               or coalesce(ubicacion.referencia, '') ilike '%' || trim(p_referencia) || '%'
               or coalesce(ubicacion.nivel, '') ilike '%' || trim(p_referencia) || '%'
               or coalesce(padre.descripcion, '') ilike '%' || trim(p_referencia) || '%'
           )
    )
    select jsonb_build_object(
        'dataSource', coalesce(
            jsonb_agg(to_jsonb(ubicaciones) order by codigo, descripcion),
            '[]'::jsonb
        ),
        'total', count(*)
    )
      from ubicaciones;
$function$;

comment on function activo.con_activo_extintor_ubicaciones(text, boolean) is
    'Lista ubicaciones jerarquicas de extintores con conteos de equipos vigentes e hijos activos.';

-- Crea o modifica una ubicacion con control optimista y proteccion contra ciclos jerarquicos.
create or replace function activo.con_activo_extintor_ubicacion_guardar(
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
    v_id_padre bigint := nullif(p_datos ->> 'id_padre', '')::bigint;
    v_codigo varchar(50) := upper(trim(p_datos ->> 'codigo'));
    v_descripcion varchar(200) := trim(p_datos ->> 'descripcion');
    v_tipo varchar(20) := upper(coalesce(nullif(trim(p_datos ->> 'tipo'), ''), 'PUNTO'));
    v_riesgo varchar(15) := upper(nullif(trim(p_datos ->> 'riesgo_incendio'), ''));
    v_superficie numeric(14, 2) := nullif(p_datos ->> 'superficie_m2', '')::numeric;
    v_posicion_x numeric(10, 4) := nullif(p_datos ->> 'posicion_x', '')::numeric;
    v_posicion_y numeric(10, 4) := nullif(p_datos ->> 'posicion_y', '')::numeric;
    v_version integer := coalesce(nullif(p_datos ->> 'version', '')::integer, 1);
    v_version_actual integer;
begin
    if p_datos is null or jsonb_typeof(p_datos) <> 'object' then
        raise exception 'La informacion de la ubicacion es requerida.';
    end if;
    if coalesce(v_codigo, '') = '' or coalesce(v_descripcion, '') = '' then
        raise exception 'El codigo y la descripcion son requeridos.';
    end if;
    if v_tipo not in ('CENTRO', 'EDIFICIO', 'PISO', 'AREA', 'ZONA', 'PUNTO') then
        raise exception 'El tipo de ubicacion no es valido.';
    end if;
    if v_riesgo is not null and v_riesgo not in ('ORDINARIO', 'ALTO') then
        raise exception 'El riesgo de incendio no es valido.';
    end if;
    if v_superficie is not null and v_superficie <= 0 then
        raise exception 'La superficie debe ser mayor que cero.';
    end if;
    if (v_posicion_x is null) <> (v_posicion_y is null)
       or v_posicion_x not between 0 and 100
       or v_posicion_y not between 0 and 100 then
        raise exception 'Las posiciones X y Y deben capturarse juntas con valores entre 0 y 100.';
    end if;
    if v_id_padre is not null then
        if v_id_padre = v_id then
            raise exception 'Una ubicacion no puede ser su propio padre.';
        end if;
        if not exists (
            select 1
              from con_activo_extintor_ubicacion
             where id = v_id_padre
               and activo
        ) then
            raise exception 'La ubicacion padre no existe o esta inactiva.';
        end if;
    end if;

    if v_id > 0 and v_id_padre is not null then
        if exists (
            with recursive descendientes as (
                select id
                  from con_activo_extintor_ubicacion
                 where id_padre = v_id
                union all
                select hija.id
                  from con_activo_extintor_ubicacion hija
                  join descendientes padre on padre.id = hija.id_padre
            )
            select 1 from descendientes where id = v_id_padre
        ) then
            raise exception 'La ubicacion padre generaria un ciclo en la jerarquia.';
        end if;
    end if;

    if v_id <= 0 then
        insert into con_activo_extintor_ubicacion
        (
            id_padre, codigo, descripcion, tipo, riesgo_incendio, superficie_m2,
            referencia, nivel, posicion_x, posicion_y, plano_referencia, activo,
            id_rh_empleado_registro
        )
        values
        (
            v_id_padre, v_codigo, v_descripcion, v_tipo, v_riesgo, v_superficie,
            nullif(trim(p_datos ->> 'referencia'), ''),
            nullif(trim(p_datos ->> 'nivel'), ''),
            v_posicion_x, v_posicion_y,
            nullif(trim(p_datos ->> 'plano_referencia'), ''),
            coalesce(nullif(p_datos ->> 'activo', '')::boolean, true),
            p_id_rh_empleado
        )
        returning id into v_id;
    else
        select version
          into v_version_actual
          from con_activo_extintor_ubicacion
         where id = v_id
         for update;

        if not found then
            raise exception 'La ubicacion solicitada no existe.';
        end if;
        if v_version_actual <> v_version then
            raise exception 'La ubicacion fue modificada por otro usuario. Recargue la informacion antes de guardar.';
        end if;

        update con_activo_extintor_ubicacion
           set id_padre = v_id_padre,
               codigo = v_codigo,
               descripcion = v_descripcion,
               tipo = v_tipo,
               riesgo_incendio = v_riesgo,
               superficie_m2 = v_superficie,
               referencia = nullif(trim(p_datos ->> 'referencia'), ''),
               nivel = nullif(trim(p_datos ->> 'nivel'), ''),
               posicion_x = v_posicion_x,
               posicion_y = v_posicion_y,
               plano_referencia = nullif(trim(p_datos ->> 'plano_referencia'), ''),
               version = version + 1,
               fecha_modificacion = current_timestamp,
               id_rh_empleado_modificacion = p_id_rh_empleado
         where id = v_id;
    end if;

    return v_id;
exception
    when unique_violation then
        raise exception 'Ya existe una ubicacion con el codigo %.', v_codigo;
end;
$function$;

comment on function activo.con_activo_extintor_ubicacion_guardar(jsonb, bigint) is
    'Crea o modifica ubicaciones de extintores con auditoria, control optimista y validacion de ciclos.';

-- Activa o inactiva una ubicacion sin eliminar registros historicos.
create or replace function activo.con_activo_extintor_ubicacion_estatus(
    p_id bigint,
    p_activo boolean,
    p_id_rh_empleado bigint,
    p_version integer
) returns bigint
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id_padre bigint;
    v_version_actual integer;
begin
    select id_padre, version
      into v_id_padre, v_version_actual
      from con_activo_extintor_ubicacion
     where id = p_id
     for update;

    if not found then
        raise exception 'La ubicacion solicitada no existe.';
    end if;
    if v_version_actual <> p_version then
        raise exception 'La ubicacion fue modificada por otro usuario. Recargue la informacion antes de continuar.';
    end if;

    if not p_activo then
        if exists (
            select 1
              from con_activo_extintor extintor
              join con_activo_extintor_estatus estatus
                on estatus.id = extintor.id_con_activo_extintor_estatus
             where extintor.id_con_activo_extintor_ubicacion = p_id
               and not estatus.es_baja
        ) then
            raise exception 'No se puede inactivar una ubicacion con extintores vigentes asignados.';
        end if;
        if exists (
            select 1
              from con_activo_extintor_ubicacion
             where id_padre = p_id
               and activo
        ) then
            raise exception 'No se puede inactivar una ubicacion con ubicaciones hijas activas.';
        end if;
    elsif v_id_padre is not null and not exists (
        select 1
          from con_activo_extintor_ubicacion
         where id = v_id_padre
           and activo
    ) then
        raise exception 'No se puede activar la ubicacion mientras su ubicacion padre permanezca inactiva.';
    end if;

    update con_activo_extintor_ubicacion
       set activo = p_activo,
           version = version + 1,
           fecha_modificacion = current_timestamp,
           id_rh_empleado_modificacion = p_id_rh_empleado
     where id = p_id;

    return p_id;
end;
$function$;

comment on function activo.con_activo_extintor_ubicacion_estatus(bigint, boolean, bigint, integer) is
    'Activa o inactiva ubicaciones sin eliminar historial y protege relaciones operativas vigentes.';

commit;
