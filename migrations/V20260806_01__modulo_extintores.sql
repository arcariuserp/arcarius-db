-- Migracion: modulo profesional de control, inspeccion y mantenimiento de extintores.
-- Modulo: Activo fijo / Extintores.
-- Compatibilidad: PostgreSQL 13 o superior.
--
-- Prerrequisitos:
--   1. Debe existir public.con_activo con llave primaria id.
--   2. Debe existir public.proveedor con llave primaria id.
--   3. El usuario ejecutor debe poder crear tablas en public y funciones en activo.
--   4. Los tokens QR se generan en la API mediante UUID.randomUUID(); no se requiere extension.
--
-- Criterios normativos incorporados como configuracion inicial:
--   - NOM-002-STPS-2010: inspeccion mensual, mantenimiento anual, recarga despues del uso
--     y altura maxima de instalacion de 1.50 m.
--   - NOM-154-SCFI-2005: prueba hidrostatica de cinco anios para los equipos cubiertos.
-- Politica interna inicial: conservar la evidencia por tres anios; el plazo es configurable.
--
-- IMPORTANTE: ejecutar primero en una base de pruebas y revisar el script de validacion.

begin;

create schema if not exists activo;

-- ================================================================================================
-- Catalogos de dominio.
-- ================================================================================================

create table if not exists con_activo_extintor_agente
(
    id bigserial primary key,
    codigo varchar(30) not null,
    descripcion varchar(120) not null,
    estado_fisico varchar(20) not null,
    requiere_manometro boolean not null default false,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint uq_ext_agente_codigo unique (codigo),
    constraint ck_ext_agente_estado check (estado_fisico in ('LIQUIDO', 'SOLIDO', 'GAS', 'MIXTO'))
);

create table if not exists con_activo_extintor_clase_fuego
(
    id bigserial primary key,
    codigo varchar(5) not null,
    descripcion varchar(200) not null,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint uq_ext_clase_codigo unique (codigo),
    constraint ck_ext_clase_codigo check (codigo in ('A', 'B', 'C', 'D', 'K'))
);

create table if not exists con_activo_extintor_estatus
(
    id bigserial primary key,
    codigo varchar(30) not null,
    descripcion varchar(120) not null,
    disponible_emergencia boolean not null default false,
    permite_inspeccion boolean not null default true,
    es_baja boolean not null default false,
    color varchar(20),
    orden integer not null default 0,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint uq_ext_estatus_codigo unique (codigo)
);

create table if not exists con_activo_extintor_ubicacion
(
    id bigserial primary key,
    id_padre bigint,
    codigo varchar(50) not null,
    descripcion varchar(200) not null,
    tipo varchar(20) not null default 'PUNTO',
    riesgo_incendio varchar(15),
    superficie_m2 numeric(14, 2),
    referencia text,
    nivel varchar(50),
    posicion_x numeric(10, 4),
    posicion_y numeric(10, 4),
    plano_referencia text,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint fk_ext_ubicacion_padre foreign key (id_padre)
        references con_activo_extintor_ubicacion(id) on delete restrict,
    constraint uq_ext_ubicacion_codigo unique (codigo),
    constraint ck_ext_ubicacion_tipo check (tipo in ('CENTRO', 'EDIFICIO', 'PISO', 'AREA', 'ZONA', 'PUNTO')),
    constraint ck_ext_ubicacion_riesgo check (riesgo_incendio is null or riesgo_incendio in ('ORDINARIO', 'ALTO')),
    constraint ck_ext_ubicacion_superficie check (superficie_m2 is null or superficie_m2 > 0),
    constraint ck_ext_ubicacion_posicion check (
        (posicion_x is null and posicion_y is null)
        or (posicion_x between 0 and 100 and posicion_y between 0 and 100)
    )
);

-- ================================================================================================
-- Ficha especializada. El tipo de id_con_activo se obtiene de la tabla real para evitar suposiciones.
-- ================================================================================================

create table if not exists con_activo_extintor
(
    id bigserial primary key,
    id_con_activo_extintor_agente bigint not null,
    id_con_activo_extintor_estatus bigint not null,
    id_con_activo_extintor_ubicacion bigint,
    tipo_equipo varchar(15) not null default 'PORTATIL',
    tipo_presurizacion varchar(20) not null default 'PERMANENTE',
    capacidad_nominal numeric(12, 3) not null,
    unidad_capacidad varchar(10) not null,
    capacidad_extintora varchar(50),
    tiene_manometro boolean not null default false,
    peso_tara_kg numeric(12, 3),
    peso_cargado_kg numeric(12, 3),
    presion_nominal numeric(12, 3),
    unidad_presion varchar(15),
    fecha_fabricacion date,
    fecha_alta date not null default current_date,
    fecha_instalacion date,
    fecha_ultimo_mantenimiento date,
    fecha_ultima_recarga date,
    fecha_ultima_prueba_hidrostatica date,
    vida_util_meses integer,
    fecha_limite_fabricante date,
    fecha_retiro date,
    motivo_retiro text,
    qr_token uuid not null,
    qr_version integer not null default 1,
    qr_activo boolean not null default true,
    observaciones text,
    version integer not null default 1,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint fk_ext_agente foreign key (id_con_activo_extintor_agente)
        references con_activo_extintor_agente(id) on delete restrict,
    constraint fk_ext_estatus foreign key (id_con_activo_extintor_estatus)
        references con_activo_extintor_estatus(id) on delete restrict,
    constraint fk_ext_ubicacion foreign key (id_con_activo_extintor_ubicacion)
        references con_activo_extintor_ubicacion(id) on delete restrict,
    constraint uq_ext_qr_token unique (qr_token),
    constraint ck_ext_tipo_equipo check (tipo_equipo in ('PORTATIL', 'MOVIL')),
    constraint ck_ext_presurizacion check (tipo_presurizacion in ('PERMANENTE', 'CARTUCHO', 'NO_APLICA')),
    constraint ck_ext_capacidad check (capacidad_nominal > 0),
    constraint ck_ext_unidad_capacidad check (unidad_capacidad in ('KG', 'L')),
    constraint ck_ext_pesos check (
        (peso_tara_kg is null or peso_tara_kg > 0)
        and (peso_cargado_kg is null or peso_cargado_kg > 0)
        and (peso_tara_kg is null or peso_cargado_kg is null or peso_cargado_kg >= peso_tara_kg)
    ),
    constraint ck_ext_vida_util check (vida_util_meses is null or vida_util_meses > 0),
    constraint ck_ext_qr_version check (qr_version > 0),
    constraint ck_ext_version check (version > 0),
    constraint ck_ext_fechas check (
        (fecha_instalacion is null or fecha_instalacion >= fecha_fabricacion or fecha_fabricacion is null)
        and (fecha_retiro is null or fecha_retiro >= fecha_alta)
    )
);

do $migration$
declare
    v_tipo_activo text;
    v_tipo_extintor text;
begin
    if to_regclass('public.con_activo') is null then
        raise exception 'No existe public.con_activo. La migracion de extintores no puede continuar.';
    end if;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_activo
      from pg_attribute a
     where a.attrelid = 'public.con_activo'::regclass
       and a.attname = 'id'
       and a.attnum > 0
       and not a.attisdropped;

    if v_tipo_activo is null then
        raise exception 'No existe public.con_activo.id.';
    end if;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_extintor
      from pg_attribute a
     where a.attrelid = 'public.con_activo_extintor'::regclass
       and a.attname = 'id_con_activo'
       and a.attnum > 0
       and not a.attisdropped;

    if v_tipo_extintor is null then
        execute format(
            'alter table public.con_activo_extintor add column id_con_activo %s',
            v_tipo_activo
        );
    elsif v_tipo_extintor <> v_tipo_activo then
        raise exception 'El tipo de con_activo_extintor.id_con_activo (%) no coincide con con_activo.id (%).',
            v_tipo_extintor, v_tipo_activo;
    end if;

    execute 'alter table public.con_activo_extintor alter column id_con_activo set not null';

    if not exists (
        select 1 from pg_constraint
         where conrelid = 'public.con_activo_extintor'::regclass
           and conname = 'uq_ext_id_con_activo'
    ) then
        execute 'alter table public.con_activo_extintor add constraint uq_ext_id_con_activo unique (id_con_activo)';
    end if;

    if not exists (
        select 1 from pg_constraint
         where conrelid = 'public.con_activo_extintor'::regclass
           and conname = 'fk_ext_con_activo'
    ) then
        execute 'alter table public.con_activo_extintor add constraint fk_ext_con_activo foreign key (id_con_activo) references public.con_activo(id) on delete restrict';
    end if;
end;
$migration$;

create table if not exists con_activo_extintor_clase
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    id_con_activo_extintor_clase_fuego bigint not null,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint fk_ext_clase_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete cascade,
    constraint fk_ext_clase_fuego foreign key (id_con_activo_extintor_clase_fuego)
        references con_activo_extintor_clase_fuego(id) on delete restrict,
    constraint uq_ext_clase unique (id_con_activo_extintor, id_con_activo_extintor_clase_fuego)
);

create table if not exists con_activo_extintor_ubicacion_historial
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    id_con_activo_extintor_ubicacion bigint not null,
    fecha_inicio timestamp with time zone not null default current_timestamp,
    fecha_fin timestamp with time zone,
    vigente boolean not null default true,
    motivo text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint fk_ext_ubih_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete restrict,
    constraint fk_ext_ubih_ubicacion foreign key (id_con_activo_extintor_ubicacion)
        references con_activo_extintor_ubicacion(id) on delete restrict,
    constraint ck_ext_ubih_fechas check (fecha_fin is null or fecha_fin >= fecha_inicio),
    constraint ck_ext_ubih_vigencia check (
        (vigente and fecha_fin is null) or (not vigente and fecha_fin is not null)
    )
);

create unique index if not exists uq_ext_ubih_vigente
    on con_activo_extintor_ubicacion_historial(id_con_activo_extintor)
    where vigente;

-- ================================================================================================
-- Configuracion de periodicidades y politicas.
-- ================================================================================================

create table if not exists con_activo_extintor_regla
(
    id bigserial primary key,
    codigo varchar(60) not null,
    descripcion varchar(250) not null,
    tipo_evento varchar(30) not null,
    id_con_activo_extintor_agente bigint,
    tipo_equipo varchar(15),
    tipo_presurizacion varchar(20),
    intervalo_meses integer,
    obligatorio_tras_uso boolean not null default false,
    referencia_normativa varchar(150),
    prioridad integer not null default 100,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint fk_ext_regla_agente foreign key (id_con_activo_extintor_agente)
        references con_activo_extintor_agente(id) on delete restrict,
    constraint uq_ext_regla_codigo unique (codigo),
    constraint ck_ext_regla_evento check (tipo_evento in ('INSPECCION', 'MANTENIMIENTO', 'RECARGA', 'PRUEBA_HIDROSTATICA', 'VIDA_UTIL')),
    constraint ck_ext_regla_tipo check (tipo_equipo is null or tipo_equipo in ('PORTATIL', 'MOVIL')),
    constraint ck_ext_regla_presion check (tipo_presurizacion is null or tipo_presurizacion in ('PERMANENTE', 'CARTUCHO', 'NO_APLICA')),
    constraint ck_ext_regla_intervalo check (intervalo_meses is null or intervalo_meses > 0),
    constraint ck_ext_regla_definicion check (intervalo_meses is not null or obligatorio_tras_uso)
);

create table if not exists con_activo_extintor_configuracion
(
    id bigserial primary key,
    codigo varchar(50) not null,
    descripcion varchar(200) not null,
    meses_inspeccion integer not null default 1,
    meses_mantenimiento integer not null default 12,
    dias_alerta integer not null default 30,
    anios_retencion_evidencia integer not null default 3,
    requiere_qr_inspeccion boolean not null default true,
    requiere_foto_falla boolean not null default true,
    permitir_reporte_publico boolean not null default false,
    url_base_qr varchar(500),
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint uq_ext_config_codigo unique (codigo),
    constraint ck_ext_config_periodos check (
        meses_inspeccion > 0 and meses_mantenimiento > 0 and dias_alerta >= 0
        and anios_retencion_evidencia >= 3
    )
);

-- ================================================================================================
-- Biblioteca de preguntas y plantillas versionadas.
-- ================================================================================================

create table if not exists con_activo_extintor_inspeccion_opcion
(
    id bigserial primary key,
    codigo varchar(60) not null,
    descripcion varchar(500) not null,
    tipo_respuesta varchar(20) not null default 'CUMPLIMIENTO',
    permite_no_aplica boolean not null default false,
    requerido boolean not null default true,
    critico boolean not null default false,
    requiere_evidencia_falla boolean not null default true,
    genera_hallazgo boolean not null default true,
    bloquea_operacion boolean not null default false,
    referencia_normativa varchar(150),
    aplica_si jsonb not null default '{}'::jsonb,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint uq_ext_opcion_codigo unique (codigo),
    constraint ck_ext_opcion_tipo check (tipo_respuesta in ('CUMPLIMIENTO', 'BOOLEANO', 'NUMERICO', 'TEXTO', 'FECHA')),
    constraint ck_ext_opcion_aplica check (jsonb_typeof(aplica_si) = 'object')
);

create table if not exists con_activo_extintor_checklist
(
    id bigserial primary key,
    codigo varchar(60) not null,
    descripcion varchar(250) not null,
    version integer not null,
    estatus varchar(20) not null default 'BORRADOR',
    oficial boolean not null default false,
    referencia_normativa varchar(200),
    vigencia_inicio date,
    vigencia_fin date,
    fecha_publicacion timestamp with time zone,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint uq_ext_checklist unique (codigo, version),
    constraint ck_ext_checklist_version check (version > 0),
    constraint ck_ext_checklist_estatus check (estatus in ('BORRADOR', 'PUBLICADO', 'INACTIVO')),
    constraint ck_ext_checklist_vigencia check (vigencia_fin is null or vigencia_inicio is null or vigencia_fin >= vigencia_inicio),
    constraint ck_ext_checklist_publicacion check (estatus <> 'PUBLICADO' or fecha_publicacion is not null)
);

create table if not exists con_activo_extintor_checklist_detalle
(
    id bigserial primary key,
    id_con_activo_extintor_checklist bigint not null,
    id_con_activo_extintor_inspeccion_opcion bigint not null,
    codigo_opcion varchar(60) not null,
    pregunta varchar(500) not null,
    tipo_respuesta varchar(20) not null,
    permite_no_aplica boolean not null,
    referencia_normativa varchar(150),
    aplica_si jsonb not null default '{}'::jsonb,
    orden integer not null,
    requerido boolean not null,
    critico boolean not null,
    requiere_evidencia_falla boolean not null,
    genera_hallazgo boolean not null,
    bloquea_operacion boolean not null,
    activo boolean not null default true,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint fk_ext_chkd_checklist foreign key (id_con_activo_extintor_checklist)
        references con_activo_extintor_checklist(id) on delete cascade,
    constraint fk_ext_chkd_opcion foreign key (id_con_activo_extintor_inspeccion_opcion)
        references con_activo_extintor_inspeccion_opcion(id) on delete restrict,
    constraint uq_ext_chkd_opcion unique (id_con_activo_extintor_checklist, id_con_activo_extintor_inspeccion_opcion),
    constraint uq_ext_chkd_codigo unique (id_con_activo_extintor_checklist, codigo_opcion),
    constraint uq_ext_chkd_orden unique (id_con_activo_extintor_checklist, orden),
    constraint ck_ext_chkd_orden check (orden > 0),
    constraint ck_ext_chkd_tipo check (tipo_respuesta in ('CUMPLIMIENTO', 'BOOLEANO', 'NUMERICO', 'TEXTO', 'FECHA')),
    constraint ck_ext_chkd_aplica check (jsonb_typeof(aplica_si) = 'object')
);

-- ================================================================================================
-- Operacion: inspecciones, hallazgos, servicios, eventualidades y movimientos.
-- ================================================================================================

create table if not exists con_activo_extintor_inspeccion
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    id_con_activo_extintor_checklist bigint not null,
    tipo varchar(20) not null default 'MENSUAL',
    periodo date not null,
    fecha_programada date,
    fecha_inicio timestamp with time zone,
    fecha_cierre timestamp with time zone,
    id_rh_empleado_inspector bigint,
    estatus varchar(20) not null default 'BORRADOR',
    resultado varchar(20) not null default 'PENDIENTE',
    qr_escaneado boolean not null default false,
    latitud numeric(10, 7),
    longitud numeric(10, 7),
    precision_metros numeric(12, 3),
    observaciones text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint fk_ext_insp_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete restrict,
    constraint fk_ext_insp_checklist foreign key (id_con_activo_extintor_checklist)
        references con_activo_extintor_checklist(id) on delete restrict,
    constraint ck_ext_insp_tipo check (tipo in ('MENSUAL', 'EXTRAORDINARIA', 'RECEPCION', 'REINSPECCION')),
    constraint ck_ext_insp_estatus check (estatus in ('BORRADOR', 'EN_PROCESO', 'CERRADA', 'CANCELADA')),
    constraint ck_ext_insp_resultado check (resultado in ('PENDIENTE', 'OPERATIVO', 'OBSERVADO', 'NO_OPERATIVO')),
    constraint ck_ext_insp_periodo check (periodo = date_trunc('month', periodo)::date),
    constraint ck_ext_insp_cierre check (
        (estatus <> 'CERRADA')
        or (fecha_cierre is not null and id_rh_empleado_inspector is not null and resultado <> 'PENDIENTE')
    ),
    constraint ck_ext_insp_geo check (
        (latitud is null and longitud is null)
        or (latitud between -90 and 90 and longitud between -180 and 180)
    )
);

create unique index if not exists uq_ext_insp_mensual_cerrada
    on con_activo_extintor_inspeccion(id_con_activo_extintor, periodo)
    where tipo = 'MENSUAL' and estatus = 'CERRADA';

create table if not exists con_activo_extintor_inspeccion_detalle
(
    id bigserial primary key,
    id_con_activo_extintor_inspeccion bigint not null,
    id_con_activo_extintor_checklist_detalle bigint,
    codigo_opcion varchar(60) not null,
    pregunta varchar(500) not null,
    referencia_normativa varchar(150),
    respuesta varchar(20) not null default 'NO_EVALUADO',
    valor_numerico numeric(18, 6),
    valor_texto text,
    cumple boolean,
    observaciones text,
    evidencia_referencia text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint fk_ext_inspd_inspeccion foreign key (id_con_activo_extintor_inspeccion)
        references con_activo_extintor_inspeccion(id) on delete cascade,
    constraint fk_ext_inspd_checkdetalle foreign key (id_con_activo_extintor_checklist_detalle)
        references con_activo_extintor_checklist_detalle(id) on delete restrict,
    constraint uq_ext_inspd_codigo unique (id_con_activo_extintor_inspeccion, codigo_opcion),
    constraint ck_ext_inspd_respuesta check (respuesta in ('CUMPLE', 'NO_CUMPLE', 'NO_APLICA', 'NO_EVALUADO'))
);

create table if not exists con_activo_extintor_hallazgo
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    id_con_activo_extintor_inspeccion bigint,
    id_con_activo_extintor_inspeccion_detalle bigint,
    codigo varchar(80) not null,
    descripcion text not null,
    severidad varchar(15) not null default 'MEDIA',
    estatus varchar(20) not null default 'ABIERTO',
    fecha_deteccion timestamp with time zone not null default current_timestamp,
    fecha_compromiso date,
    id_rh_empleado_responsable bigint,
    accion_correctiva text,
    fecha_resolucion timestamp with time zone,
    id_rh_empleado_resolucion bigint,
    evidencia_resolucion text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint fk_ext_hall_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete restrict,
    constraint fk_ext_hall_inspeccion foreign key (id_con_activo_extintor_inspeccion)
        references con_activo_extintor_inspeccion(id) on delete restrict,
    constraint fk_ext_hall_detalle foreign key (id_con_activo_extintor_inspeccion_detalle)
        references con_activo_extintor_inspeccion_detalle(id) on delete restrict,
    constraint uq_ext_hall_codigo unique (codigo),
    constraint ck_ext_hall_severidad check (severidad in ('BAJA', 'MEDIA', 'ALTA', 'CRITICA')),
    constraint ck_ext_hall_estatus check (estatus in ('ABIERTO', 'ASIGNADO', 'EN_PROCESO', 'RESUELTO', 'CANCELADO')),
    constraint ck_ext_hall_resolucion check (
        (estatus <> 'RESUELTO')
        or (fecha_resolucion is not null and id_rh_empleado_resolucion is not null and accion_correctiva is not null)
    )
);

create table if not exists con_activo_extintor_servicio
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    id_con_activo_extintor_sustituto bigint,
    tipo varchar(30) not null,
    fecha_servicio date not null,
    fecha_retorno date,
    resultado varchar(20) not null default 'APROBADO',
    capacidad_resultante numeric(12, 3),
    presion_resultante numeric(12, 3),
    prestador_nombre varchar(250),
    prestador_rfc varchar(20),
    numero_dictamen varchar(100),
    vigencia_dictamen date,
    prestador_verificado_nom_154 boolean not null default false,
    etiqueta_vigente boolean,
    collarin_vigente boolean,
    sello_garantia_vigente boolean,
    garantia_hasta date,
    partes_reemplazadas jsonb not null default '[]'::jsonb,
    costo numeric(18, 6),
    certificado_referencia text,
    observaciones text,
    estatus varchar(20) not null default 'CERRADO',
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint fk_ext_serv_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete restrict,
    constraint fk_ext_serv_sustituto foreign key (id_con_activo_extintor_sustituto)
        references con_activo_extintor(id) on delete restrict,
    constraint ck_ext_serv_tipo check (tipo in ('MANTENIMIENTO', 'RECARGA', 'MANTENIMIENTO_RECARGA', 'PRUEBA_HIDROSTATICA', 'REPARACION', 'DIAGNOSTICO_BAJA')),
    constraint ck_ext_serv_resultado check (resultado in ('APROBADO', 'RECHAZADO', 'CONDICIONADO')),
    constraint ck_ext_serv_estatus check (estatus in ('PROGRAMADO', 'EN_PROCESO', 'CERRADO', 'CANCELADO')),
    constraint ck_ext_serv_fechas check (fecha_retorno is null or fecha_retorno >= fecha_servicio),
    constraint ck_ext_serv_partes check (jsonb_typeof(partes_reemplazadas) = 'array'),
    constraint ck_ext_serv_costo check (costo is null or costo >= 0),
    constraint ck_ext_serv_nom154 check (not prestador_verificado_nom_154 or numero_dictamen is not null),
    constraint ck_ext_serv_sustituto check (id_con_activo_extintor_sustituto is null or id_con_activo_extintor_sustituto <> id_con_activo_extintor)
);

-- El prestador del servicio se toma del catalogo existente proveedor. El tipo de id_proveedor
-- se obtiene de proveedor.id y se conserva una instantanea de nombre/RFC en cada servicio.
do $migration$
declare
    v_tipo_proveedor text;
    v_tipo_servicio text;
begin
    if to_regclass('public.proveedor') is null then
        raise exception 'No existe public.proveedor. La migracion de extintores no puede continuar.';
    end if;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_proveedor
      from pg_attribute a
     where a.attrelid = 'public.proveedor'::regclass
       and a.attname = 'id'
       and a.attnum > 0
       and not a.attisdropped;

    if v_tipo_proveedor is null then
        raise exception 'No existe public.proveedor.id.';
    end if;

    select format_type(a.atttypid, a.atttypmod)
      into v_tipo_servicio
      from pg_attribute a
     where a.attrelid = 'public.con_activo_extintor_servicio'::regclass
       and a.attname = 'id_proveedor'
       and a.attnum > 0
       and not a.attisdropped;

    if v_tipo_servicio is null then
        execute format(
            'alter table public.con_activo_extintor_servicio add column id_proveedor %s',
            v_tipo_proveedor
        );
    elsif v_tipo_servicio <> v_tipo_proveedor then
        raise exception 'El tipo de con_activo_extintor_servicio.id_proveedor (%) no coincide con proveedor.id (%).',
            v_tipo_servicio, v_tipo_proveedor;
    end if;

    if not exists (
        select 1 from pg_constraint
         where conrelid = 'public.con_activo_extintor_servicio'::regclass
           and conname = 'fk_ext_serv_proveedor'
    ) then
        execute 'alter table public.con_activo_extintor_servicio add constraint fk_ext_serv_proveedor foreign key (id_proveedor) references public.proveedor(id) on delete restrict';
    end if;

    if not exists (
        select 1 from pg_constraint
         where conrelid = 'public.con_activo_extintor_servicio'::regclass
           and conname = 'ck_ext_serv_proveedor_requerido'
    ) then
        execute $check$
            alter table public.con_activo_extintor_servicio
            add constraint ck_ext_serv_proveedor_requerido check (
                estatus <> 'CERRADO'
                or tipo not in ('MANTENIMIENTO', 'RECARGA', 'MANTENIMIENTO_RECARGA', 'PRUEBA_HIDROSTATICA', 'REPARACION')
                or id_proveedor is not null
            )
        $check$;
    end if;
end;
$migration$;

create table if not exists con_activo_extintor_eventualidad
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    tipo varchar(30) not null,
    fecha_evento timestamp with time zone not null default current_timestamp,
    severidad varchar(15) not null default 'MEDIA',
    descripcion text not null,
    accion_inmediata text,
    requiere_recarga boolean not null default false,
    requiere_inspeccion boolean not null default true,
    estatus varchar(20) not null default 'ABIERTO',
    fecha_cierre timestamp with time zone,
    evidencia_referencia text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    fecha_modificacion timestamp with time zone,
    id_rh_empleado_modificacion bigint,
    constraint fk_ext_event_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete restrict,
    constraint ck_ext_event_tipo check (tipo in ('USO', 'DESCARGA_ACCIDENTAL', 'DANO', 'FUGA', 'ROBO', 'PERDIDA', 'VANDALISMO', 'EXPOSICION_FUEGO', 'OBSTRUCCION', 'OTRO')),
    constraint ck_ext_event_severidad check (severidad in ('BAJA', 'MEDIA', 'ALTA', 'CRITICA')),
    constraint ck_ext_event_estatus check (estatus in ('ABIERTO', 'EN_ATENCION', 'CERRADO', 'CANCELADO')),
    constraint ck_ext_event_cierre check (estatus <> 'CERRADO' or fecha_cierre is not null)
);

create table if not exists con_activo_extintor_movimiento
(
    id bigserial primary key,
    id_con_activo_extintor bigint not null,
    id_con_activo_extintor_relacionado bigint,
    id_ubicacion_origen bigint,
    id_ubicacion_destino bigint,
    tipo varchar(25) not null,
    fecha_inicio timestamp with time zone not null default current_timestamp,
    fecha_fin timestamp with time zone,
    observaciones text,
    fecha_registro timestamp with time zone not null default current_timestamp,
    id_rh_empleado_registro bigint,
    constraint fk_ext_mov_extintor foreign key (id_con_activo_extintor)
        references con_activo_extintor(id) on delete restrict,
    constraint fk_ext_mov_relacionado foreign key (id_con_activo_extintor_relacionado)
        references con_activo_extintor(id) on delete restrict,
    constraint fk_ext_mov_origen foreign key (id_ubicacion_origen)
        references con_activo_extintor_ubicacion(id) on delete restrict,
    constraint fk_ext_mov_destino foreign key (id_ubicacion_destino)
        references con_activo_extintor_ubicacion(id) on delete restrict,
    constraint ck_ext_mov_tipo check (tipo in ('REUBICACION', 'SUSTITUCION', 'PRESTAMO', 'DEVOLUCION', 'RETIRO', 'REINSTALACION')),
    constraint ck_ext_mov_fechas check (fecha_fin is null or fecha_fin >= fecha_inicio),
    constraint ck_ext_mov_relacionado check (id_con_activo_extintor_relacionado is null or id_con_activo_extintor_relacionado <> id_con_activo_extintor)
);

-- ================================================================================================
-- Indices operativos.
-- ================================================================================================

create index if not exists idx_ext_agente on con_activo_extintor(id_con_activo_extintor_agente);
create index if not exists idx_ext_estatus on con_activo_extintor(id_con_activo_extintor_estatus);
create index if not exists idx_ext_ubicacion on con_activo_extintor(id_con_activo_extintor_ubicacion);
create index if not exists idx_ext_fecha_mantenimiento on con_activo_extintor(fecha_ultimo_mantenimiento);
create index if not exists idx_ext_fecha_hidro on con_activo_extintor(fecha_ultima_prueba_hidrostatica);
create index if not exists idx_ext_insp_ext_periodo on con_activo_extintor_inspeccion(id_con_activo_extintor, periodo desc);
create index if not exists idx_ext_insp_estatus on con_activo_extintor_inspeccion(estatus, periodo);
create index if not exists idx_ext_hall_ext_estatus on con_activo_extintor_hallazgo(id_con_activo_extintor, estatus);
create index if not exists idx_ext_hall_compromiso on con_activo_extintor_hallazgo(fecha_compromiso) where estatus not in ('RESUELTO', 'CANCELADO');
create index if not exists idx_ext_serv_ext_fecha on con_activo_extintor_servicio(id_con_activo_extintor, fecha_servicio desc);
create index if not exists idx_ext_serv_proveedor on con_activo_extintor_servicio(id_proveedor);
create index if not exists idx_ext_event_ext_fecha on con_activo_extintor_eventualidad(id_con_activo_extintor, fecha_evento desc);
create index if not exists idx_ext_mov_ext_fecha on con_activo_extintor_movimiento(id_con_activo_extintor, fecha_inicio desc);

-- ================================================================================================
-- Datos semilla. ON CONFLICT DO NOTHING evita sobrescribir configuraciones posteriores del cliente.
-- ================================================================================================

insert into con_activo_extintor_agente
    (codigo, descripcion, estado_fisico, requiere_manometro)
values
    ('AGUA', 'Agua', 'LIQUIDO', true),
    ('PQS_ABC', 'Polvo quimico seco tipo ABC', 'SOLIDO', true),
    ('PQS_BC', 'Polvo quimico seco tipo BC', 'SOLIDO', true),
    ('CO2', 'Bioxido de carbono', 'GAS', false),
    ('AGENTE_LIMPIO', 'Agente limpio', 'GAS', true),
    ('ESPUMA', 'Espuma mecanica', 'MIXTO', true),
    ('ESPECIAL_D', 'Agente especial para fuego clase D', 'SOLIDO', false),
    ('QUIMICO_HUMEDO', 'Quimico humedo', 'LIQUIDO', true)
on conflict (codigo) do nothing;

insert into con_activo_extintor_clase_fuego (codigo, descripcion)
values
    ('A', 'Solidos combustibles ordinarios'),
    ('B', 'Liquidos y gases inflamables'),
    ('C', 'Equipos electricos energizados'),
    ('D', 'Metales combustibles'),
    ('K', 'Aceites y grasas de cocina')
on conflict (codigo) do nothing;

insert into con_activo_extintor_estatus
    (codigo, descripcion, disponible_emergencia, permite_inspeccion, es_baja, color, orden)
values
    ('OPERATIVO', 'Operativo', true, true, false, 'success', 10),
    ('OBSERVADO', 'Operativo con observaciones', true, true, false, 'warning', 20),
    ('FUERA_SERVICIO', 'Fuera de servicio', false, true, false, 'danger', 30),
    ('EN_MANTENIMIENTO', 'En mantenimiento', false, true, false, 'info', 40),
    ('BAJA', 'Baja definitiva', false, false, true, 'secondary', 50)
on conflict (codigo) do nothing;

insert into con_activo_extintor_configuracion
    (codigo, descripcion, meses_inspeccion, meses_mantenimiento, dias_alerta,
     anios_retencion_evidencia, requiere_qr_inspeccion, requiere_foto_falla,
     permitir_reporte_publico)
values
    ('GENERAL', 'Configuracion general del modulo de extintores', 1, 12, 30, 3, true, true, false)
on conflict (codigo) do nothing;

insert into con_activo_extintor_regla
    (codigo, descripcion, tipo_evento, intervalo_meses, obligatorio_tras_uso,
     referencia_normativa, prioridad)
values
    ('INSPECCION_MENSUAL', 'Revision mensual del extintor', 'INSPECCION', 1, false, 'NOM-002-STPS-2010 7.2', 10),
    ('MANTENIMIENTO_ANUAL', 'Mantenimiento al menos una vez por anio', 'MANTENIMIENTO', 12, false, 'NOM-002-STPS-2010 7.18', 10),
    ('RECARGA_DESPUES_USO', 'Recarga obligatoria despues del uso', 'RECARGA', null, true, 'NOM-002-STPS-2010 7.19', 10)
on conflict (codigo) do nothing;

insert into con_activo_extintor_regla
    (codigo, descripcion, tipo_evento, id_con_activo_extintor_agente,
     intervalo_meses, obligatorio_tras_uso, referencia_normativa, prioridad)
select datos.codigo, datos.descripcion, 'PRUEBA_HIDROSTATICA', agente.id,
       60, false, 'NOM-154-SCFI-2005 5.6', 10
  from (values
        ('HIDRO_AGUA_5_ANIOS', 'Prueba hidrostatica para cilindro a base de agua', 'AGUA'),
        ('HIDRO_PQS_ABC_5_ANIOS', 'Prueba hidrostatica para cilindro PQS ABC', 'PQS_ABC'),
        ('HIDRO_PQS_BC_5_ANIOS', 'Prueba hidrostatica para cilindro PQS BC', 'PQS_BC'),
        ('HIDRO_CO2_5_ANIOS', 'Prueba hidrostatica para cilindro de CO2', 'CO2')
       ) as datos(codigo, descripcion, codigo_agente)
  join con_activo_extintor_agente agente on agente.codigo = datos.codigo_agente
on conflict (codigo) do nothing;

insert into con_activo_extintor_inspeccion_opcion
    (codigo, descripcion, tipo_respuesta, permite_no_aplica, requerido, critico,
     requiere_evidencia_falla, genera_hallazgo, bloquea_operacion,
     referencia_normativa, aplica_si)
values
    ('UBICACION_ASIGNADA', 'El extintor se encuentra en la ubicacion asignada.', 'CUMPLIMIENTO', false, true, true, true, true, false, 'NOM-002-STPS-2010 7.2 a)', '{}'::jsonb),
    ('VISIBLE_ACCESIBLE', 'La ubicacion es visible, de facil acceso y libre de obstaculos.', 'CUMPLIMIENTO', false, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 b)', '{}'::jsonb),
    ('SENALIZACION', 'El extintor cuenta con senalizacion vigente y visible.', 'CUMPLIMIENTO', false, true, false, true, true, false, 'NOM-002-STPS-2010 7.2 c)', '{}'::jsonb),
    ('SELLO_INTACTO', 'El sello o fleje de garantia se encuentra sin violar.', 'CUMPLIMIENTO', false, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 d)', '{}'::jsonb),
    ('MANOMETRO_OPERABLE', 'La aguja del manometro indica presion en la zona operable.', 'CUMPLIMIENTO', true, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 e)', '{"tiene_manometro":true}'::jsonb),
    ('CAPACIDAD_CO2', 'El extintor conserva la capacidad nominal indicada por el fabricante.', 'CUMPLIMIENTO', true, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 f)', '{"agente":"CO2"}'::jsonb),
    ('SIN_ACTIVACION', 'No existe evidencia de activacion del equipo.', 'CUMPLIMIENTO', true, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 g)', '{"tipo_presurizacion":"CARTUCHO"}'::jsonb),
    ('RUEDAS_ESTADO', 'Las ruedas y el sistema de traslado se encuentran en buen estado.', 'CUMPLIMIENTO', true, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 h)', '{"tipo_equipo":"MOVIL"}'::jsonb),
    ('SIN_DANO_FISICO', 'No presenta corrosion, fuga de presion, obstruccion, golpes o deformaciones.', 'CUMPLIMIENTO', false, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 i)', '{}'::jsonb),
    ('COMPONENTES_ESTADO', 'Manguera, boquilla y palanca no presentan danos que afecten la operacion.', 'CUMPLIMIENTO', false, true, true, true, true, true, 'NOM-002-STPS-2010 7.2 j)', '{}'::jsonb),
    ('ETIQUETA_LEGIBLE', 'La etiqueta, placa o grabado se encuentra legible y sin alteraciones.', 'CUMPLIMIENTO', false, true, false, true, true, false, 'NOM-002-STPS-2010 7.2 k)', '{}'::jsonb),
    ('ETIQUETA_VIGENTE', 'La etiqueta contiene informacion vigente del mantenimiento y prestador.', 'CUMPLIMIENTO', true, true, false, true, true, false, 'NOM-002-STPS-2010 7.2 l)', '{}'::jsonb),
    ('COLLARIN_PQS', 'El extintor de polvo quimico seco cuenta con collarin vigente.', 'CUMPLIMIENTO', true, true, false, true, true, false, 'NOM-002-STPS-2010 7.2 m)', '{"agentes":["PQS_ABC","PQS_BC"]}'::jsonb),
    ('ALTURA_INSTALACION', 'La parte mas alta del extintor se encuentra a no mas de 1.50 m del piso.', 'CUMPLIMIENTO', false, true, false, true, true, false, 'NOM-002-STPS-2010 7.17 f)', '{}'::jsonb),
    ('PROTECCION_AMBIENTAL', 'El extintor esta protegido contra danos y condiciones ambientales.', 'CUMPLIMIENTO', false, true, false, true, true, false, 'NOM-002-STPS-2010 7.17 g)', '{}'::jsonb),
    ('CLASE_COMPATIBLE', 'El agente y las clases de fuego son compatibles con el riesgo del area.', 'CUMPLIMIENTO', false, true, true, true, true, true, 'NOM-002-STPS-2010 7.17 a)', '{}'::jsonb),
    ('REEMPLAZO_EQUIVALENTE', 'Existe reemplazo del mismo tipo y capacidad mientras el equipo esta en servicio.', 'CUMPLIMIENTO', true, true, true, true, true, true, 'NOM-002-STPS-2010 7.18', '{"estatus":"EN_MANTENIMIENTO"}'::jsonb)
on conflict (codigo) do nothing;

insert into con_activo_extintor_checklist
    (codigo, descripcion, version, estatus, oficial, referencia_normativa,
     vigencia_inicio, fecha_publicacion)
values
    ('NOM002_MENSUAL', 'Revision mensual de extintores NOM-002-STPS-2010', 1,
     'PUBLICADO', true, 'NOM-002-STPS-2010 7.2, 7.17, 7.18 y 7.19', current_date, current_timestamp)
on conflict (codigo, version) do nothing;

with orden_opcion(codigo, orden) as
(
    values
        ('UBICACION_ASIGNADA', 1),
        ('VISIBLE_ACCESIBLE', 2),
        ('SENALIZACION', 3),
        ('SELLO_INTACTO', 4),
        ('MANOMETRO_OPERABLE', 5),
        ('CAPACIDAD_CO2', 6),
        ('SIN_ACTIVACION', 7),
        ('RUEDAS_ESTADO', 8),
        ('SIN_DANO_FISICO', 9),
        ('COMPONENTES_ESTADO', 10),
        ('ETIQUETA_LEGIBLE', 11),
        ('ETIQUETA_VIGENTE', 12),
        ('COLLARIN_PQS', 13),
        ('ALTURA_INSTALACION', 14),
        ('PROTECCION_AMBIENTAL', 15),
        ('CLASE_COMPATIBLE', 16),
        ('REEMPLAZO_EQUIVALENTE', 17)
)
insert into con_activo_extintor_checklist_detalle
    (id_con_activo_extintor_checklist, id_con_activo_extintor_inspeccion_opcion,
     codigo_opcion, pregunta, tipo_respuesta, permite_no_aplica, referencia_normativa,
     aplica_si, orden, requerido, critico, requiere_evidencia_falla,
     genera_hallazgo, bloquea_operacion)
select checklist.id, opcion.id, opcion.codigo, opcion.descripcion, opcion.tipo_respuesta,
       opcion.permite_no_aplica, opcion.referencia_normativa, opcion.aplica_si,
       orden_opcion.orden, opcion.requerido, opcion.critico,
       opcion.requiere_evidencia_falla, opcion.genera_hallazgo, opcion.bloquea_operacion
  from orden_opcion
  join con_activo_extintor_inspeccion_opcion opcion
    on opcion.codigo = orden_opcion.codigo
  join con_activo_extintor_checklist checklist
    on checklist.codigo = 'NOM002_MENSUAL' and checklist.version = 1
on conflict (id_con_activo_extintor_checklist, id_con_activo_extintor_inspeccion_opcion) do nothing;

-- ================================================================================================
-- Funciones de consulta. Todas se crean dentro del schema activo.
-- ================================================================================================

-- Objetivo: concentrar las fechas y condiciones de cumplimiento de un extintor.
create or replace function activo.con_activo_extintor_vencimientos(
    p_id_con_activo_extintor bigint
) returns table
(
    fecha_ultima_inspeccion date,
    inspeccion_mes_actual boolean,
    fecha_limite_inspeccion date,
    fecha_ultimo_mantenimiento date,
    fecha_proximo_mantenimiento date,
    fecha_ultima_hidrostatica date,
    fecha_proxima_hidrostatica date,
    fecha_limite_vida_util date,
    recarga_pendiente boolean
)
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select
        inspeccion.ultima_fecha,
        coalesce(inspeccion.mes_actual, false),
        (date_trunc('month', current_date) + interval '1 month - 1 day')::date,
        mantenimiento.ultima_fecha,
        case
            when mantenimiento.ultima_fecha is null then null
            else (mantenimiento.ultima_fecha
                + make_interval(months => coalesce(config.meses_mantenimiento, 12)))::date
        end,
        hidro.ultima_fecha,
        case
            when hidro.ultima_fecha is null or regla_hidro.intervalo_meses is null then null
            else (hidro.ultima_fecha + make_interval(months => regla_hidro.intervalo_meses))::date
        end,
        coalesce(
            extintor.fecha_limite_fabricante,
            case
                when extintor.fecha_fabricacion is not null and extintor.vida_util_meses is not null
                    then (extintor.fecha_fabricacion + make_interval(months => extintor.vida_util_meses))::date
                else null
            end
        ),
        exists (
            select 1
              from con_activo_extintor_eventualidad eventualidad
             where eventualidad.id_con_activo_extintor = extintor.id
               and eventualidad.requiere_recarga
               and eventualidad.estatus in ('ABIERTO', 'EN_ATENCION')
        )
      from con_activo_extintor extintor
      left join lateral (
          select
              max(ins.fecha_cierre)::date as ultima_fecha,
              bool_or(
                  ins.estatus = 'CERRADA'
                  and ins.tipo = 'MENSUAL'
                  and ins.periodo = date_trunc('month', current_date)::date
              ) as mes_actual
            from con_activo_extintor_inspeccion ins
           where ins.id_con_activo_extintor = extintor.id
             and ins.estatus = 'CERRADA'
      ) inspeccion on true
      left join lateral (
          select coalesce(
                     max(servicio.fecha_servicio) filter (
                         where servicio.estatus = 'CERRADO'
                           and servicio.resultado in ('APROBADO', 'CONDICIONADO')
                           and servicio.tipo in ('MANTENIMIENTO', 'MANTENIMIENTO_RECARGA')
                     ),
                     extintor.fecha_ultimo_mantenimiento,
                     extintor.fecha_alta
                 ) as ultima_fecha
            from con_activo_extintor_servicio servicio
           where servicio.id_con_activo_extintor = extintor.id
      ) mantenimiento on true
      left join lateral (
          select coalesce(
                     max(servicio.fecha_servicio) filter (
                         where servicio.estatus = 'CERRADO'
                           and servicio.resultado = 'APROBADO'
                           and servicio.tipo = 'PRUEBA_HIDROSTATICA'
                     ),
                     extintor.fecha_ultima_prueba_hidrostatica,
                     extintor.fecha_fabricacion
                 ) as ultima_fecha
            from con_activo_extintor_servicio servicio
           where servicio.id_con_activo_extintor = extintor.id
      ) hidro on true
      left join lateral (
          select regla.intervalo_meses
            from con_activo_extintor_regla regla
           where regla.tipo_evento = 'PRUEBA_HIDROSTATICA'
             and regla.activo
             and (regla.id_con_activo_extintor_agente is null
                  or regla.id_con_activo_extintor_agente = extintor.id_con_activo_extintor_agente)
             and (regla.tipo_equipo is null or regla.tipo_equipo = extintor.tipo_equipo)
             and (regla.tipo_presurizacion is null or regla.tipo_presurizacion = extintor.tipo_presurizacion)
           order by
                 (regla.id_con_activo_extintor_agente is not null)::integer desc,
                 (regla.tipo_equipo is not null)::integer desc,
                 (regla.tipo_presurizacion is not null)::integer desc,
                 regla.prioridad
           limit 1
      ) regla_hidro on true
      left join lateral (
          select configuracion.meses_mantenimiento
            from con_activo_extintor_configuracion configuracion
           where configuracion.activo
           order by (configuracion.codigo = 'GENERAL') desc, configuracion.id
           limit 1
      ) config on true
     where extintor.id = p_id_con_activo_extintor;
$function$;

comment on function activo.con_activo_extintor_vencimientos(bigint) is
    'Calcula inspeccion, mantenimiento, hidrostatica, vida util y recarga pendiente de un extintor.';

-- Objetivo: devolver los catalogos y el checklist publicado para formularios Angular.
create or replace function activo.con_activo_extintor_catalogos()
returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select jsonb_build_object(
        'agentes', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', agente.id,
                'codigo', agente.codigo,
                'descripcion', agente.descripcion,
                'estado_fisico', agente.estado_fisico,
                'requiere_manometro', agente.requiere_manometro
            ) order by agente.descripcion)
              from con_activo_extintor_agente agente
             where agente.activo
        ), '[]'::jsonb),
        'clases_fuego', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', clase.id,
                'codigo', clase.codigo,
                'descripcion', clase.descripcion
            ) order by clase.codigo)
              from con_activo_extintor_clase_fuego clase
             where clase.activo
        ), '[]'::jsonb),
        'estatus', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', estatus.id,
                'codigo', estatus.codigo,
                'descripcion', estatus.descripcion,
                'disponible_emergencia', estatus.disponible_emergencia,
                'permite_inspeccion', estatus.permite_inspeccion,
                'color', estatus.color
            ) order by estatus.orden, estatus.descripcion)
              from con_activo_extintor_estatus estatus
             where estatus.activo
        ), '[]'::jsonb),
        'ubicaciones', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', ubicacion.id,
                'id_padre', ubicacion.id_padre,
                'codigo', ubicacion.codigo,
                'descripcion', ubicacion.descripcion,
                'tipo', ubicacion.tipo,
                'riesgo_incendio', ubicacion.riesgo_incendio,
                'nivel', ubicacion.nivel
            ) order by ubicacion.codigo, ubicacion.descripcion)
              from con_activo_extintor_ubicacion ubicacion
             where ubicacion.activo
        ), '[]'::jsonb),
        'checklists', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', checklist.id,
                'codigo', checklist.codigo,
                'descripcion', checklist.descripcion,
                'version', checklist.version,
                'oficial', checklist.oficial,
                'referencia_normativa', checklist.referencia_normativa
            ) order by checklist.descripcion, checklist.version desc)
              from con_activo_extintor_checklist checklist
             where checklist.activo and checklist.estatus = 'PUBLICADO'
               and (checklist.vigencia_inicio is null or checklist.vigencia_inicio <= current_date)
               and (checklist.vigencia_fin is null or checklist.vigencia_fin >= current_date)
        ), '[]'::jsonb),
        'configuracion', coalesce((
            select to_jsonb(configuracion)
              from con_activo_extintor_configuracion configuracion
             where configuracion.activo
             order by (configuracion.codigo = 'GENERAL') desc, configuracion.id
             limit 1
        ), '{}'::jsonb)
    );
$function$;

comment on function activo.con_activo_extintor_catalogos() is
    'Devuelve agentes, clases, estatus, ubicaciones, checklists y configuracion.';

-- Objetivo: buscar prestadores de mantenimiento en el catalogo corporativo proveedor.
create or replace function activo.con_activo_extintor_proveedores(
    p_referencia text default '',
    p_limite integer default 50
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select coalesce(jsonb_agg(jsonb_build_object(
        'id', datos.id,
        'rfc', datos.rfc,
        'nombre', datos.nombre,
        'correo', datos.correo,
        'id_proveedor_estatus', datos.id_proveedor_estatus
    ) order by datos.nombre), '[]'::jsonb)
      from (
          select
              proveedor.id,
              proveedor.rfc,
              nullif(trim(concat_ws(' ', proveedor.nombre, proveedor.paterno, proveedor.materno)), '') as nombre,
              proveedor.correo,
              proveedor.id_proveedor_estatus
            from proveedor
           where coalesce(trim(p_referencia), '') = ''
              or concat_ws(' ', proveedor.rfc, proveedor.nombre, proveedor.paterno,
                                proveedor.materno, proveedor.correo)
                 ilike '%' || trim(p_referencia) || '%'
           order by proveedor.nombre, proveedor.paterno, proveedor.materno
           limit least(greatest(coalesce(p_limite, 50), 1), 200)
      ) datos;
$function$;

comment on function activo.con_activo_extintor_proveedores(text, integer) is
    'Busca prestadores en public.proveedor para seleccionarlos en servicios de extintores.';

-- Objetivo: cargar la ficha completa por el identificador de con_activo.
create or replace function activo.con_activo_extintor_carga(
    p_id_con_activo bigint
) returns jsonb
language plpgsql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_respuesta jsonb;
begin
    select jsonb_build_object(
        'id', extintor.id,
        'id_con_activo', extintor.id_con_activo,
        'activo', jsonb_build_object(
            'id', activo_fijo.id,
            'codigo', activo_fijo.codigo,
            'descripcion', activo_fijo.descripcion,
            'serie', activo_fijo.serie,
            'modelo', activo_fijo.modelo
        ),
        'agente', jsonb_build_object(
            'id', agente.id,
            'codigo', agente.codigo,
            'descripcion', agente.descripcion
        ),
        'estatus', jsonb_build_object(
            'id', estatus.id,
            'codigo', estatus.codigo,
            'descripcion', estatus.descripcion,
            'disponible_emergencia', estatus.disponible_emergencia,
            'color', estatus.color
        ),
        'ubicacion', case when ubicacion.id is null then null else jsonb_build_object(
            'id', ubicacion.id,
            'codigo', ubicacion.codigo,
            'descripcion', ubicacion.descripcion,
            'tipo', ubicacion.tipo,
            'riesgo_incendio', ubicacion.riesgo_incendio,
            'referencia', ubicacion.referencia
        ) end,
        'tipo_equipo', extintor.tipo_equipo,
        'tipo_presurizacion', extintor.tipo_presurizacion,
        'capacidad_nominal', extintor.capacidad_nominal,
        'unidad_capacidad', extintor.unidad_capacidad,
        'capacidad_extintora', extintor.capacidad_extintora,
        'tiene_manometro', extintor.tiene_manometro,
        'peso_tara_kg', extintor.peso_tara_kg,
        'peso_cargado_kg', extintor.peso_cargado_kg,
        'presion_nominal', extintor.presion_nominal,
        'unidad_presion', extintor.unidad_presion,
        'fecha_fabricacion', extintor.fecha_fabricacion,
        'fecha_alta', extintor.fecha_alta,
        'fecha_instalacion', extintor.fecha_instalacion,
        'fecha_ultimo_mantenimiento', extintor.fecha_ultimo_mantenimiento,
        'fecha_ultima_recarga', extintor.fecha_ultima_recarga,
        'fecha_ultima_prueba_hidrostatica', extintor.fecha_ultima_prueba_hidrostatica,
        'vida_util_meses', extintor.vida_util_meses,
        'fecha_limite_fabricante', extintor.fecha_limite_fabricante,
        'qr_token', extintor.qr_token,
        'qr_version', extintor.qr_version,
        'qr_activo', extintor.qr_activo,
        'observaciones', extintor.observaciones,
        'version', extintor.version,
        'clases_fuego', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', clase.id,
                'codigo', clase.codigo,
                'descripcion', clase.descripcion
            ) order by clase.codigo)
              from con_activo_extintor_clase relacion
              join con_activo_extintor_clase_fuego clase
                on clase.id = relacion.id_con_activo_extintor_clase_fuego
             where relacion.id_con_activo_extintor = extintor.id
        ), '[]'::jsonb),
        'vencimientos', coalesce((
            select to_jsonb(vencimientos)
              from activo.con_activo_extintor_vencimientos(extintor.id) vencimientos
        ), '{}'::jsonb),
        'hallazgos_abiertos', coalesce((
            select jsonb_agg(jsonb_build_object(
                'id', hallazgo.id,
                'codigo', hallazgo.codigo,
                'descripcion', hallazgo.descripcion,
                'severidad', hallazgo.severidad,
                'estatus', hallazgo.estatus,
                'fecha_deteccion', hallazgo.fecha_deteccion,
                'fecha_compromiso', hallazgo.fecha_compromiso
            ) order by hallazgo.fecha_deteccion desc)
              from con_activo_extintor_hallazgo hallazgo
             where hallazgo.id_con_activo_extintor = extintor.id
               and hallazgo.estatus not in ('RESUELTO', 'CANCELADO')
        ), '[]'::jsonb),
        'checklist_vigente', coalesce((
            select jsonb_build_object(
                'id', checklist.id,
                'codigo', checklist.codigo,
                'descripcion', checklist.descripcion,
                'version', checklist.version,
                'referencia_normativa', checklist.referencia_normativa,
                'opciones', coalesce((
                    select jsonb_agg(jsonb_build_object(
                        'id', detalle.id,
                        'codigo', detalle.codigo_opcion,
                        'pregunta', detalle.pregunta,
                        'tipo_respuesta', detalle.tipo_respuesta,
                        'permite_no_aplica', detalle.permite_no_aplica,
                        'referencia_normativa', detalle.referencia_normativa,
                        'aplica_si', detalle.aplica_si,
                        'orden', detalle.orden,
                        'requerido', detalle.requerido,
                        'critico', detalle.critico,
                        'requiere_evidencia_falla', detalle.requiere_evidencia_falla,
                        'genera_hallazgo', detalle.genera_hallazgo,
                        'bloquea_operacion', detalle.bloquea_operacion
                    ) order by detalle.orden)
                      from con_activo_extintor_checklist_detalle detalle
                     where detalle.id_con_activo_extintor_checklist = checklist.id
                       and detalle.activo
                ), '[]'::jsonb)
            )
              from con_activo_extintor_checklist checklist
             where checklist.activo and checklist.estatus = 'PUBLICADO'
               and (checklist.vigencia_inicio is null or checklist.vigencia_inicio <= current_date)
               and (checklist.vigencia_fin is null or checklist.vigencia_fin >= current_date)
             order by checklist.oficial desc, checklist.version desc
             limit 1
        ), '{}'::jsonb)
    )
      into v_respuesta
      from con_activo_extintor extintor
      join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
      join con_activo_extintor_agente agente on agente.id = extintor.id_con_activo_extintor_agente
      join con_activo_extintor_estatus estatus on estatus.id = extintor.id_con_activo_extintor_estatus
      left join con_activo_extintor_ubicacion ubicacion on ubicacion.id = extintor.id_con_activo_extintor_ubicacion
     where extintor.id_con_activo = p_id_con_activo;

    return coalesce(v_respuesta, '{}'::jsonb);
end;
$function$;

comment on function activo.con_activo_extintor_carga(bigint) is
    'Carga la ficha tecnica, vencimientos, clases, hallazgos y checklist vigente por id_con_activo.';

-- Objetivo: resolver de manera segura un QR activo sin exponer identificadores en el codigo impreso.
create or replace function activo.con_activo_extintor_identificar(
    p_qr_token uuid
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select coalesce((
        select jsonb_build_object(
            'id_con_activo', extintor.id_con_activo,
            'codigo', activo_fijo.codigo,
            'descripcion', activo_fijo.descripcion,
            'serie', activo_fijo.serie,
            'agente', agente.descripcion,
            'capacidad', concat(extintor.capacidad_nominal, ' ', extintor.unidad_capacidad),
            'estatus', estatus.codigo,
            'estatus_descripcion', estatus.descripcion,
            'disponible_emergencia', estatus.disponible_emergencia,
            'ubicacion', ubicacion.descripcion,
            'vencimientos', coalesce((
                select to_jsonb(vencimientos)
                  from activo.con_activo_extintor_vencimientos(extintor.id) vencimientos
            ), '{}'::jsonb)
        )
          from con_activo_extintor extintor
          join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
          join con_activo_extintor_agente agente on agente.id = extintor.id_con_activo_extintor_agente
          join con_activo_extintor_estatus estatus on estatus.id = extintor.id_con_activo_extintor_estatus
          left join con_activo_extintor_ubicacion ubicacion on ubicacion.id = extintor.id_con_activo_extintor_ubicacion
         where extintor.qr_token = p_qr_token
           and extintor.qr_activo
    ), '{}'::jsonb);
$function$;

comment on function activo.con_activo_extintor_identificar(uuid) is
    'Devuelve informacion operativa limitada para un token QR valido y activo.';

-- Objetivo: listado paginado y filtrable para el catalogo principal.
create or replace function activo.con_activo_extintor_listado(
    p_referencia text default '',
    p_id_ubicacion bigint default null,
    p_id_estatus bigint default null,
    p_solo_vencidos boolean default false,
    p_limite integer default 100,
    p_desplazamiento integer default 0
) returns jsonb
language plpgsql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_respuesta jsonb;
    v_limite integer := least(greatest(coalesce(p_limite, 100), 1), 500);
    v_desplazamiento integer := greatest(coalesce(p_desplazamiento, 0), 0);
begin
    with base as
    (
        select
            extintor.id,
            extintor.id_con_activo,
            activo_fijo.codigo,
            activo_fijo.descripcion,
            activo_fijo.serie,
            activo_fijo.modelo,
            agente.codigo as codigo_agente,
            agente.descripcion as agente,
            concat(extintor.capacidad_nominal, ' ', extintor.unidad_capacidad) as capacidad,
            estatus.id as id_estatus,
            estatus.codigo as codigo_estatus,
            estatus.descripcion as estatus,
            estatus.disponible_emergencia,
            ubicacion.id as id_ubicacion,
            ubicacion.codigo as codigo_ubicacion,
            ubicacion.descripcion as ubicacion,
            vencimientos.fecha_ultima_inspeccion,
            vencimientos.inspeccion_mes_actual,
            vencimientos.fecha_limite_inspeccion,
            vencimientos.fecha_proximo_mantenimiento,
            vencimientos.fecha_proxima_hidrostatica,
            vencimientos.fecha_limite_vida_util,
            vencimientos.recarga_pendiente,
            coalesce(hallazgos.criticos_abiertos, 0) as hallazgos_criticos
          from con_activo_extintor extintor
          join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
          join con_activo_extintor_agente agente on agente.id = extintor.id_con_activo_extintor_agente
          join con_activo_extintor_estatus estatus on estatus.id = extintor.id_con_activo_extintor_estatus
          left join con_activo_extintor_ubicacion ubicacion on ubicacion.id = extintor.id_con_activo_extintor_ubicacion
          left join lateral activo.con_activo_extintor_vencimientos(extintor.id) vencimientos on true
          left join lateral (
              select count(*) as criticos_abiertos
                from con_activo_extintor_hallazgo hallazgo
               where hallazgo.id_con_activo_extintor = extintor.id
                 and hallazgo.severidad = 'CRITICA'
                 and hallazgo.estatus not in ('RESUELTO', 'CANCELADO')
          ) hallazgos on true
         where (coalesce(trim(p_referencia), '') = ''
                or concat_ws(' ', activo_fijo.codigo, activo_fijo.descripcion,
                                  activo_fijo.serie, activo_fijo.modelo,
                                  ubicacion.codigo, ubicacion.descripcion)
                   ilike '%' || trim(p_referencia) || '%')
           and (p_id_ubicacion is null or ubicacion.id = p_id_ubicacion)
           and (p_id_estatus is null or estatus.id = p_id_estatus)
    ), clasificado as
    (
        select base.*,
               case
                   when not base.disponible_emergencia then 'NO_OPERATIVO'
                   when base.recarga_pendiente then 'RECARGA_PENDIENTE'
                   when base.hallazgos_criticos > 0 then 'HALLAZGO_CRITICO'
                   when base.fecha_proximo_mantenimiento < current_date
                     or base.fecha_proxima_hidrostatica < current_date
                     or base.fecha_limite_vida_util < current_date then 'VENCIDO'
                   when not coalesce(base.inspeccion_mes_actual, false) then 'PENDIENTE_INSPECCION'
                   when base.fecha_proximo_mantenimiento <= current_date + 30
                     or base.fecha_proxima_hidrostatica <= current_date + 30
                     or base.fecha_limite_vida_util <= current_date + 30 then 'POR_VENCER'
                   else 'CUMPLE'
               end as estado_cumplimiento
          from base
    ), pagina as
    (
        select clasificado.*, count(*) over() as total_registros
          from clasificado
         where not coalesce(p_solo_vencidos, false)
            or clasificado.estado_cumplimiento in (
                'NO_OPERATIVO', 'RECARGA_PENDIENTE', 'HALLAZGO_CRITICO',
                'VENCIDO', 'PENDIENTE_INSPECCION', 'POR_VENCER'
            )
         order by clasificado.descripcion, clasificado.codigo
         limit v_limite offset v_desplazamiento
    )
    select jsonb_build_object(
        'dataSource', coalesce(
            jsonb_agg(to_jsonb(pagina) - 'total_registros' order by pagina.descripcion, pagina.codigo),
            '[]'::jsonb
        ),
        'total', coalesce(max(pagina.total_registros), 0),
        'limite', v_limite,
        'desplazamiento', v_desplazamiento,
        'columnas', jsonb_build_array(
            jsonb_build_object('name', 'Codigo', 'prop', 'codigo'),
            jsonb_build_object('name', 'Extintor', 'prop', 'descripcion'),
            jsonb_build_object('name', 'Serie', 'prop', 'serie'),
            jsonb_build_object('name', 'Agente', 'prop', 'agente'),
            jsonb_build_object('name', 'Capacidad', 'prop', 'capacidad'),
            jsonb_build_object('name', 'Ubicacion', 'prop', 'ubicacion'),
            jsonb_build_object('name', 'Estatus', 'prop', 'estatus'),
            jsonb_build_object('name', 'Cumplimiento', 'prop', 'estado_cumplimiento')
        )
    ) into v_respuesta
      from pagina;

    return coalesce(v_respuesta, jsonb_build_object(
        'dataSource', '[]'::jsonb,
        'total', 0,
        'limite', v_limite,
        'desplazamiento', v_desplazamiento,
        'columnas', '[]'::jsonb
    ));
end;
$function$;

comment on function activo.con_activo_extintor_listado(text, bigint, bigint, boolean, integer, integer) is
    'Listado paginado de extintores con filtros y estado calculado de cumplimiento.';

-- Objetivo: indicadores ejecutivos del modulo.
create or replace function activo.con_activo_extintor_dashboard()
returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    with resumen as
    (
        select
            extintor.id,
            estatus.disponible_emergencia,
            vencimientos.inspeccion_mes_actual,
            vencimientos.fecha_proximo_mantenimiento,
            vencimientos.fecha_proxima_hidrostatica,
            vencimientos.fecha_limite_vida_util,
            vencimientos.recarga_pendiente,
            exists (
                select 1
                  from con_activo_extintor_hallazgo hallazgo
                 where hallazgo.id_con_activo_extintor = extintor.id
                   and hallazgo.severidad = 'CRITICA'
                   and hallazgo.estatus not in ('RESUELTO', 'CANCELADO')
            ) as hallazgo_critico
          from con_activo_extintor extintor
          join con_activo_extintor_estatus estatus
            on estatus.id = extintor.id_con_activo_extintor_estatus
          left join lateral activo.con_activo_extintor_vencimientos(extintor.id) vencimientos on true
    )
    select jsonb_build_object(
        'fecha_corte', current_timestamp,
        'total', count(*),
        'operativos', count(*) filter (where disponible_emergencia),
        'no_operativos', count(*) filter (where not disponible_emergencia),
        'inspecciones_pendientes', count(*) filter (where not coalesce(inspeccion_mes_actual, false)),
        'mantenimientos_vencidos', count(*) filter (where fecha_proximo_mantenimiento < current_date),
        'hidrostaticas_vencidas', count(*) filter (where fecha_proxima_hidrostatica < current_date),
        'vidas_utiles_vencidas', count(*) filter (where fecha_limite_vida_util < current_date),
        'recargas_pendientes', count(*) filter (where recarga_pendiente),
        'hallazgos_criticos', count(*) filter (where hallazgo_critico),
        'por_vencer_30_dias', count(*) filter (
            where fecha_proximo_mantenimiento between current_date and current_date + 30
               or fecha_proxima_hidrostatica between current_date and current_date + 30
               or fecha_limite_vida_util between current_date and current_date + 30
        ),
        'cumplimiento_porcentaje', case when count(*) = 0 then 100 else round(
            100.0 * count(*) filter (
                where disponible_emergencia
                  and coalesce(inspeccion_mes_actual, false)
                  and not recarga_pendiente
                  and not hallazgo_critico
                  and (fecha_proximo_mantenimiento is null or fecha_proximo_mantenimiento >= current_date)
                  and (fecha_proxima_hidrostatica is null or fecha_proxima_hidrostatica >= current_date)
                  and (fecha_limite_vida_util is null or fecha_limite_vida_util >= current_date)
            ) / count(*), 2
        ) end
    )
      from resumen;
$function$;

comment on function activo.con_activo_extintor_dashboard() is
    'Indicadores de disponibilidad, inspecciones, vencimientos, recargas y hallazgos.';

-- Objetivo: extintores que aun no tienen una inspeccion mensual cerrada en el periodo solicitado.
create or replace function activo.con_activo_extintor_inspecciones_pendientes(
    p_periodo date default date_trunc('month', current_date)::date,
    p_id_ubicacion bigint default null
) returns jsonb
language sql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
    select coalesce(jsonb_agg(jsonb_build_object(
        'id_con_activo_extintor', extintor.id,
        'id_con_activo', extintor.id_con_activo,
        'codigo', activo_fijo.codigo,
        'descripcion', activo_fijo.descripcion,
        'serie', activo_fijo.serie,
        'ubicacion', ubicacion.descripcion,
        'estatus', estatus.descripcion,
        'periodo', date_trunc('month', p_periodo)::date,
        'fecha_limite', (date_trunc('month', p_periodo) + interval '1 month - 1 day')::date
    ) order by ubicacion.descripcion nulls last, activo_fijo.descripcion), '[]'::jsonb)
      from con_activo_extintor extintor
      join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
      join con_activo_extintor_estatus estatus on estatus.id = extintor.id_con_activo_extintor_estatus
      left join con_activo_extintor_ubicacion ubicacion on ubicacion.id = extintor.id_con_activo_extintor_ubicacion
     where estatus.permite_inspeccion
       and (p_id_ubicacion is null or ubicacion.id = p_id_ubicacion)
       and not exists (
           select 1
             from con_activo_extintor_inspeccion inspeccion
            where inspeccion.id_con_activo_extintor = extintor.id
              and inspeccion.tipo = 'MENSUAL'
              and inspeccion.estatus = 'CERRADA'
              and inspeccion.periodo = date_trunc('month', p_periodo)::date
       );
$function$;

comment on function activo.con_activo_extintor_inspecciones_pendientes(date, bigint) is
    'Lista extintores pendientes de inspeccion mensual por periodo y ubicacion.';

-- Objetivo: linea de tiempo unificada e inmutable de cada extintor.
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
        select id
          from con_activo_extintor
         where id_con_activo = p_id_con_activo
    ), eventos as
    (
        select
            inspeccion.fecha_cierre as fecha,
            'INSPECCION'::text as categoria,
            inspeccion.tipo::text as tipo,
            concat('Inspeccion ', lower(inspeccion.tipo), ': ', inspeccion.resultado)::text as descripcion,
            inspeccion.estatus::text as estatus,
            inspeccion.id as id_referencia,
            jsonb_build_object(
                'periodo', inspeccion.periodo,
                'resultado', inspeccion.resultado,
                'inspector', inspeccion.id_rh_empleado_inspector,
                'qr_escaneado', inspeccion.qr_escaneado
            ) as detalle
          from con_activo_extintor_inspeccion inspeccion
         where inspeccion.id_con_activo_extintor = (select id from extintor_objetivo)
           and inspeccion.estatus in ('CERRADA', 'CANCELADA')

        union all

        select
            servicio.fecha_servicio::timestamp with time zone,
            'SERVICIO',
            servicio.tipo,
            concat('Servicio ', lower(replace(servicio.tipo, '_', ' ')), ': ', servicio.resultado),
            servicio.estatus,
            servicio.id,
            jsonb_build_object(
                'id_proveedor', servicio.id_proveedor,
                'prestador', coalesce(
                    servicio.prestador_nombre,
                    nullif(trim(concat_ws(' ', proveedor.nombre, proveedor.paterno, proveedor.materno)), '')
                ),
                'prestador_rfc', coalesce(servicio.prestador_rfc, proveedor.rfc),
                'numero_dictamen', servicio.numero_dictamen,
                'vigencia_dictamen', servicio.vigencia_dictamen,
                'prestador_verificado_nom_154', servicio.prestador_verificado_nom_154,
                'resultado', servicio.resultado,
                'costo', servicio.costo,
                'certificado_referencia', servicio.certificado_referencia
            )
          from con_activo_extintor_servicio servicio
          left join proveedor on proveedor.id = servicio.id_proveedor
         where servicio.id_con_activo_extintor = (select id from extintor_objetivo)

        union all

        select
            eventualidad.fecha_evento,
            'EVENTUALIDAD',
            eventualidad.tipo,
            eventualidad.descripcion,
            eventualidad.estatus,
            eventualidad.id,
            jsonb_build_object(
                'severidad', eventualidad.severidad,
                'accion_inmediata', eventualidad.accion_inmediata,
                'requiere_recarga', eventualidad.requiere_recarga,
                'requiere_inspeccion', eventualidad.requiere_inspeccion
            )
          from con_activo_extintor_eventualidad eventualidad
         where eventualidad.id_con_activo_extintor = (select id from extintor_objetivo)

        union all

        select
            movimiento.fecha_inicio,
            'MOVIMIENTO',
            movimiento.tipo,
            coalesce(movimiento.observaciones, concat('Movimiento ', lower(movimiento.tipo))),
            case when movimiento.fecha_fin is null then 'VIGENTE' else 'CERRADO' end,
            movimiento.id,
            jsonb_build_object(
                'ubicacion_origen', origen.descripcion,
                'ubicacion_destino', destino.descripcion,
                'fecha_fin', movimiento.fecha_fin,
                'id_extintor_relacionado', movimiento.id_con_activo_extintor_relacionado
            )
          from con_activo_extintor_movimiento movimiento
          left join con_activo_extintor_ubicacion origen on origen.id = movimiento.id_ubicacion_origen
          left join con_activo_extintor_ubicacion destino on destino.id = movimiento.id_ubicacion_destino
         where movimiento.id_con_activo_extintor = (select id from extintor_objetivo)

        union all

        select
            hallazgo.fecha_deteccion,
            'HALLAZGO',
            hallazgo.severidad,
            hallazgo.descripcion,
            hallazgo.estatus,
            hallazgo.id,
            jsonb_build_object(
                'codigo', hallazgo.codigo,
                'fecha_compromiso', hallazgo.fecha_compromiso,
                'accion_correctiva', hallazgo.accion_correctiva,
                'fecha_resolucion', hallazgo.fecha_resolucion
            )
          from con_activo_extintor_hallazgo hallazgo
         where hallazgo.id_con_activo_extintor = (select id from extintor_objetivo)
    )
    select coalesce(jsonb_agg(to_jsonb(historial) order by historial.fecha desc), '[]'::jsonb)
      from (
          select *
            from eventos
           where fecha is not null
           order by fecha desc
           limit least(greatest(coalesce(p_limite, 500), 1), 2000)
      ) historial;
$function$;

comment on function activo.con_activo_extintor_historial(bigint, integer) is
    'Linea de tiempo de inspecciones, servicios, eventualidades, movimientos y hallazgos.';

-- Objetivo: registro mensual conforme a NOM-002-STPS-2010 numeral 7.3.
create or replace function activo.con_activo_extintor_reporte_mensual(
    p_anio integer,
    p_mes integer,
    p_id_ubicacion bigint default null
) returns jsonb
language plpgsql
stable
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_periodo date;
    v_respuesta jsonb;
begin
    if p_anio < 2000 or p_anio > 2200 then
        raise exception 'El anio debe estar entre 2000 y 2200.';
    end if;
    if p_mes < 1 or p_mes > 12 then
        raise exception 'El mes debe estar entre 1 y 12.';
    end if;

    v_periodo := make_date(p_anio, p_mes, 1);

    with registros as
    (
        select
            inspeccion.id,
            extintor.id_con_activo,
            activo_fijo.codigo,
            activo_fijo.descripcion as extintor,
            activo_fijo.serie,
            ubicacion.codigo as codigo_ubicacion,
            ubicacion.descripcion as ubicacion,
            inspeccion.fecha_cierre as fecha_revision,
            inspeccion.id_rh_empleado_inspector,
            nullif(trim(concat_ws(' ', empleado.nombre, empleado.paterno, empleado.materno)), '') as inspector,
            inspeccion.resultado,
            inspeccion.observaciones,
            coalesce((
                select jsonb_agg(jsonb_build_object(
                    'codigo', detalle.codigo_opcion,
                    'pregunta', detalle.pregunta,
                    'respuesta', detalle.respuesta,
                    'cumple', detalle.cumple,
                    'observaciones', detalle.observaciones,
                    'evidencia_referencia', detalle.evidencia_referencia
                ) order by detalle.id)
                  from con_activo_extintor_inspeccion_detalle detalle
                 where detalle.id_con_activo_extintor_inspeccion = inspeccion.id
            ), '[]'::jsonb) as resultados_revision,
            coalesce((
                select jsonb_agg(jsonb_build_object(
                    'codigo', hallazgo.codigo,
                    'descripcion', hallazgo.descripcion,
                    'severidad', hallazgo.severidad,
                    'estatus', hallazgo.estatus,
                    'fecha_compromiso', hallazgo.fecha_compromiso,
                    'accion_correctiva', hallazgo.accion_correctiva,
                    'fecha_resolucion', hallazgo.fecha_resolucion,
                    'evidencia_resolucion', hallazgo.evidencia_resolucion
                ) order by hallazgo.fecha_deteccion)
                  from con_activo_extintor_hallazgo hallazgo
                 where hallazgo.id_con_activo_extintor_inspeccion = inspeccion.id
            ), '[]'::jsonb) as anomalias_y_seguimiento
          from con_activo_extintor_inspeccion inspeccion
          join con_activo_extintor extintor on extintor.id = inspeccion.id_con_activo_extintor
          join con_activo activo_fijo on activo_fijo.id = extintor.id_con_activo
          left join con_activo_extintor_ubicacion ubicacion on ubicacion.id = extintor.id_con_activo_extintor_ubicacion
          left join rh_empleado empleado on empleado.id = inspeccion.id_rh_empleado_inspector
         where inspeccion.tipo = 'MENSUAL'
           and inspeccion.estatus = 'CERRADA'
           and inspeccion.periodo = v_periodo
           and (p_id_ubicacion is null or ubicacion.id = p_id_ubicacion)
    )
    select jsonb_build_object(
        'norma', 'NOM-002-STPS-2010',
        'numeral', '7.3',
        'periodo', v_periodo,
        'fecha_generacion', current_timestamp,
        'total_inspeccionados', count(*),
        'operativos', count(*) filter (where registros.resultado = 'OPERATIVO'),
        'observados', count(*) filter (where registros.resultado = 'OBSERVADO'),
        'no_operativos', count(*) filter (where registros.resultado = 'NO_OPERATIVO'),
        'dataSource', coalesce(jsonb_agg(to_jsonb(registros) order by registros.ubicacion, registros.extintor), '[]'::jsonb),
        'columnas', jsonb_build_array(
            jsonb_build_object('name', 'Codigo', 'prop', 'codigo'),
            jsonb_build_object('name', 'Extintor', 'prop', 'extintor'),
            jsonb_build_object('name', 'Ubicacion', 'prop', 'ubicacion'),
            jsonb_build_object('name', 'Fecha revision', 'prop', 'fecha_revision'),
            jsonb_build_object('name', 'Inspector', 'prop', 'inspector'),
            jsonb_build_object('name', 'Resultado', 'prop', 'resultado'),
            jsonb_build_object('name', 'Anomalias y seguimiento', 'prop', 'anomalias_y_seguimiento')
        )
    ) into v_respuesta
      from registros;

    return v_respuesta;
end;
$function$;

comment on function activo.con_activo_extintor_reporte_mensual(integer, integer, bigint) is
    'Registro mensual con fecha, inspector, resultados, anomalias y seguimiento conforme NOM-002 7.3.';

-- ================================================================================================
-- Proteccion de evidencia historica y plantillas publicadas.
-- ================================================================================================

create or replace function activo.con_activo_extintor_proteger_cierre()
returns trigger
language plpgsql
security invoker
set search_path = public, activo, pg_temp
as $function$
begin
    if tg_op = 'DELETE' and old.estatus in ('CERRADA', 'CERRADO') then
        raise exception 'No se puede eliminar un registro historico cerrado de %. Use cancelacion o un registro de correccion.', tg_table_name;
    end if;

    if tg_op = 'UPDATE' and old.estatus in ('CERRADA', 'CERRADO') then
        raise exception 'No se puede modificar un registro historico cerrado de %. Genere un registro de correccion.', tg_table_name;
    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;
    return new;
end;
$function$;

create or replace function activo.con_activo_extintor_proteger_detalle()
returns trigger
language plpgsql
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id_inspeccion bigint;
    v_estatus varchar(20);
begin
    if tg_op = 'DELETE' then
        v_id_inspeccion := old.id_con_activo_extintor_inspeccion;
    else
        v_id_inspeccion := new.id_con_activo_extintor_inspeccion;
    end if;

    select inspeccion.estatus
      into v_estatus
      from con_activo_extintor_inspeccion inspeccion
     where inspeccion.id = v_id_inspeccion;

    if v_estatus = 'CERRADA' then
        raise exception 'No se pueden modificar respuestas de una inspeccion cerrada.';
    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;
    return new;
end;
$function$;

create or replace function activo.con_activo_extintor_proteger_checklist()
returns trigger
language plpgsql
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_id_checklist bigint;
    v_estatus varchar(20);
begin
    if tg_table_name = 'con_activo_extintor_checklist' then
        if tg_op = 'DELETE' and old.estatus = 'PUBLICADO' then
            raise exception 'No se puede eliminar un checklist publicado.';
        end if;

        if tg_op = 'UPDATE' and old.estatus = 'PUBLICADO' and (
            new.codigo is distinct from old.codigo
            or new.descripcion is distinct from old.descripcion
            or new.version is distinct from old.version
            or new.oficial is distinct from old.oficial
            or new.referencia_normativa is distinct from old.referencia_normativa
            or new.vigencia_inicio is distinct from old.vigencia_inicio
        ) then
            raise exception 'El contenido de un checklist publicado es inmutable; cree una nueva version.';
        end if;

        if tg_op = 'DELETE' then
            return old;
        end if;
        return new;
    end if;

    if tg_op = 'DELETE' then
        v_id_checklist := old.id_con_activo_extintor_checklist;
    else
        v_id_checklist := new.id_con_activo_extintor_checklist;
    end if;

    select checklist.estatus
      into v_estatus
      from con_activo_extintor_checklist checklist
     where checklist.id = v_id_checklist;

    if v_estatus = 'PUBLICADO' then
        raise exception 'No se puede modificar el detalle de un checklist publicado; cree una nueva version.';
    end if;

    if tg_op = 'DELETE' then
        return old;
    end if;
    return new;
end;
$function$;

drop trigger if exists trg_ext_insp_proteger_cierre on con_activo_extintor_inspeccion;
create trigger trg_ext_insp_proteger_cierre
before update or delete on con_activo_extintor_inspeccion
for each row execute function activo.con_activo_extintor_proteger_cierre();

drop trigger if exists trg_ext_serv_proteger_cierre on con_activo_extintor_servicio;
create trigger trg_ext_serv_proteger_cierre
before update or delete on con_activo_extintor_servicio
for each row execute function activo.con_activo_extintor_proteger_cierre();

drop trigger if exists trg_ext_inspd_proteger on con_activo_extintor_inspeccion_detalle;
create trigger trg_ext_inspd_proteger
before insert or update or delete on con_activo_extintor_inspeccion_detalle
for each row execute function activo.con_activo_extintor_proteger_detalle();

drop trigger if exists trg_ext_chk_proteger on con_activo_extintor_checklist;
create trigger trg_ext_chk_proteger
before update or delete on con_activo_extintor_checklist
for each row execute function activo.con_activo_extintor_proteger_checklist();

drop trigger if exists trg_ext_chkd_proteger on con_activo_extintor_checklist_detalle;
create trigger trg_ext_chkd_proteger
before insert or update or delete on con_activo_extintor_checklist_detalle
for each row execute function activo.con_activo_extintor_proteger_checklist();

commit;
