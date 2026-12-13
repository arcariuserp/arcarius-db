-- Arcarius SI Tablero - Widget Editor
-- Script de compatibilidad para bases donde las tablas rpt_widget_* ya existen
-- pero fueron creadas con columnas incompletas.
--
-- Ejecutar antes de:
--   functions/tablero/widget_editor_repository_functions.sql
--
-- Este script no elimina columnas ni datos existentes.

begin;

create table if not exists rpt_widget
(
    id bigserial primary key
);

alter table rpt_widget
add column if not exists codigo varchar(80),
add column if not exists nombre varchar(150),
add column if not exists descripcion varchar(500),
add column if not exists modulo varchar(80),
add column if not exists etiquetas jsonb default '[]'::jsonb,
add column if not exists activo boolean default true,
add column if not exists id_rh_empleado_creacion bigint,
add column if not exists fecha_registro timestamp without time zone default now(),
add column if not exists fecha_actualizacion timestamp without time zone default now();

update rpt_widget set codigo = 'widget_' || id::text where codigo is null or codigo = '';
update rpt_widget set nombre = codigo where nombre is null or nombre = '';
update rpt_widget set etiquetas = '[]'::jsonb where etiquetas is null;
update rpt_widget set activo = true where activo is null;
update rpt_widget set id_rh_empleado_creacion = 0 where id_rh_empleado_creacion is null;
update rpt_widget set fecha_registro = now() where fecha_registro is null;
update rpt_widget set fecha_actualizacion = now() where fecha_actualizacion is null;

create table if not exists rpt_widget_version
(
    id bigserial primary key
);

alter table rpt_widget_version
add column if not exists id_rpt_widget bigint,
add column if not exists numero_version integer,
add column if not exists estado varchar(20) default 'borrador',
add column if not exists consulta_sql text,
add column if not exists tipo_visualizacion varchar(30) default 'table',
add column if not exists visualizacion jsonb default '{}'::jsonb,
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists observaciones varchar(500),
add column if not exists checksum varchar(128),
add column if not exists id_rh_empleado_creacion bigint,
add column if not exists id_rh_empleado_publicacion bigint,
add column if not exists fecha_registro timestamp without time zone default now(),
add column if not exists fecha_publicacion timestamp without time zone;

alter table rpt_widget_version drop constraint if exists ck_rpt_widget_version_estado;

update rpt_widget_version set numero_version = 1 where numero_version is null;
update rpt_widget_version set estado = 'borrador' where estado is null or estado = '';
update rpt_widget_version
set estado = case lower(estado)
    when 'draft' then 'borrador'
    when 'published' then 'publicado'
    when 'publish' then 'publicado'
    when 'archived' then 'archivado'
    else lower(estado)
end
where estado is not null;
update rpt_widget_version
set estado = 'borrador'
where estado not in ('borrador', 'publicado', 'archivado');
update rpt_widget_version set consulta_sql = '' where consulta_sql is null;
update rpt_widget_version
set tipo_visualizacion = coalesce(
    nullif(visualizacion->>'tipo', ''),
    nullif(visualizacion->>'tipoVisualizacion', ''),
    'table'
)
where tipo_visualizacion is null or tipo_visualizacion = '';
update rpt_widget_version set visualizacion = '{}'::jsonb where visualizacion is null;
update rpt_widget_version set configuracion = '{}'::jsonb where configuracion is null;
update rpt_widget_version set id_rh_empleado_creacion = 0 where id_rh_empleado_creacion is null;
update rpt_widget_version set fecha_registro = now() where fecha_registro is null;

create table if not exists rpt_widget_parametro
(
    id bigserial primary key
);

alter table rpt_widget_parametro
add column if not exists id_rpt_widget_version bigint,
add column if not exists clave varchar(80),
add column if not exists nombre varchar(80),
add column if not exists etiqueta varchar(150),
add column if not exists tipo varchar(30) default 'text',
add column if not exists tipo_dato varchar(30) default 'text',
add column if not exists control varchar(30) default 'text',
add column if not exists tipo_control varchar(30) default 'text',
add column if not exists requerido boolean default false,
add column if not exists valor_default jsonb,
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists orden integer default 0,
add column if not exists activo boolean default true;

alter table rpt_widget_parametro drop constraint if exists ck_rpt_widget_parametro_tipo;

update rpt_widget_parametro set nombre = 'parametro_' || id::text where nombre is null or nombre = '';
update rpt_widget_parametro set clave = nombre where clave is null or clave = '';
update rpt_widget_parametro set etiqueta = nombre where etiqueta is null or etiqueta = '';
update rpt_widget_parametro set tipo = coalesce(nullif(tipo, ''), nullif(tipo_dato, ''), 'text') where tipo is null or tipo = '';
update rpt_widget_parametro
set tipo = case lower(tipo)
    when 'string' then 'text'
    when 'int' then 'integer'
    when 'numeric' then 'decimal'
    when 'daterange' then 'date-range'
    when 'multiselect' then 'multi-select'
    else lower(tipo)
end
where tipo is not null;
update rpt_widget_parametro
set tipo = 'text'
where tipo not in ('text', 'number', 'integer', 'decimal', 'date', 'date-range', 'boolean', 'select', 'multi-select');
update rpt_widget_parametro set tipo_dato = tipo where tipo_dato is null or tipo_dato = '';
update rpt_widget_parametro set control = coalesce(nullif(control, ''), nullif(tipo_control, ''), 'text') where control is null or control = '';
update rpt_widget_parametro set tipo_control = control where tipo_control is null or tipo_control = '';
update rpt_widget_parametro set requerido = false where requerido is null;
update rpt_widget_parametro set configuracion = '{}'::jsonb where configuracion is null;
update rpt_widget_parametro set orden = 0 where orden is null;
update rpt_widget_parametro set activo = true where activo is null;

create table if not exists rpt_widget_columna
(
    id bigserial primary key
);

alter table rpt_widget_columna
add column if not exists id_rpt_widget_version bigint,
add column if not exists nombre varchar(120),
add column if not exists etiqueta varchar(150),
add column if not exists tipo_jdbc integer,
add column if not exists tipo_base_datos varchar(80),
add column if not exists clase_java varchar(150),
add column if not exists rol_semantico varchar(30) default 'dimension',
add column if not exists formato varchar(30),
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists orden integer default 0,
add column if not exists activo boolean default true;

alter table rpt_widget_columna drop constraint if exists ck_rpt_widget_columna_rol;

update rpt_widget_columna set nombre = 'columna_' || id::text where nombre is null or nombre = '';
update rpt_widget_columna set etiqueta = nombre where etiqueta is null or etiqueta = '';
do $$
begin
    if exists (
        select 1
        from pg_attribute
        where attrelid = 'rpt_widget_columna'::regclass
          and attname = 'nombre_columna'
          and not attisdropped
    ) then
        update rpt_widget_columna
        set nombre_columna = coalesce(nullif(nombre_columna, ''), nombre, 'columna_' || id::text)
        where nombre_columna is null or nombre_columna = '';

        create or replace function tablero.widget_editor_columna_legacy_sync()
        returns trigger
        language plpgsql
        as $fn$
        begin
            if new.nombre_columna is null or new.nombre_columna = '' then
                new.nombre_columna := coalesce(new.nombre, 'columna_' || new.id::text);
            end if;
            return new;
        end;
        $fn$;

        drop trigger if exists trg_widget_editor_columna_legacy_sync on rpt_widget_columna;
        create trigger trg_widget_editor_columna_legacy_sync
        before insert or update on rpt_widget_columna
        for each row execute function tablero.widget_editor_columna_legacy_sync();
    end if;
end;
$$;
update rpt_widget_columna set rol_semantico = 'dimension' where rol_semantico is null or rol_semantico = '';
update rpt_widget_columna
set rol_semantico = case lower(rol_semantico)
    when 'dimension' then 'dimension'
    when 'categoria' then 'dimension'
    when 'measure' then 'medida'
    when 'metric' then 'medida'
    when 'medida' then 'medida'
    when 'serie' then 'serie'
    when 'series' then 'serie'
    when 'category' then 'dimension'
    when 'fecha' then 'fecha'
    when 'date' then 'fecha'
    when 'datetime' then 'fecha'
    when 'date_time' then 'fecha'
    when 'valor' then 'valor'
    when 'value' then 'valor'
    when 'link' then 'link'
    when 'texto' then 'texto'
    when 'text' then 'texto'
    when 'label' then 'texto'
    else 'dimension'
end
where rol_semantico is not null;
update rpt_widget_columna
set rol_semantico = 'dimension'
where rol_semantico not in ('dimension', 'medida', 'serie', 'fecha', 'valor', 'link', 'texto');
create or replace function tablero.widget_editor_columna_rol_sync()
returns trigger
language plpgsql
as $$
begin
    new.rol_semantico := case lower(coalesce(nullif(new.rol_semantico, ''), 'dimension'))
        when 'dimension' then 'dimension'
        when 'categoria' then 'dimension'
        when 'category' then 'dimension'
        when 'medida' then 'medida'
        when 'measure' then 'medida'
        when 'metric' then 'medida'
        when 'serie' then 'serie'
        when 'series' then 'serie'
        when 'fecha' then 'fecha'
        when 'date' then 'fecha'
        when 'datetime' then 'fecha'
        when 'date_time' then 'fecha'
        when 'valor' then 'valor'
        when 'value' then 'valor'
        when 'link' then 'link'
        when 'texto' then 'texto'
        when 'text' then 'texto'
        when 'label' then 'texto'
        else 'dimension'
    end;
    return new;
end;
$$;

drop trigger if exists trg_widget_editor_columna_rol_sync on rpt_widget_columna;
create trigger trg_widget_editor_columna_rol_sync
before insert or update on rpt_widget_columna
for each row execute function tablero.widget_editor_columna_rol_sync();
update rpt_widget_columna set configuracion = '{}'::jsonb where configuracion is null;
update rpt_widget_columna set orden = 0 where orden is null;
update rpt_widget_columna set activo = true where activo is null;

create table if not exists rpt_widget_interaccion
(
    id bigserial primary key
);

alter table rpt_widget_interaccion
add column if not exists id_rpt_widget_version bigint,
add column if not exists evento varchar(30) default 'pointClick',
add column if not exists accion varchar(30) default 'filter',
add column if not exists campo_origen varchar(120),
add column if not exists destino_tipo varchar(30),
add column if not exists destino varchar(250),
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists orden integer default 0,
add column if not exists activo boolean default true;

update rpt_widget_interaccion set evento = 'pointClick' where evento is null or evento = '';
update rpt_widget_interaccion set accion = 'filter' where accion is null or accion = '';
update rpt_widget_interaccion set configuracion = '{}'::jsonb where configuracion is null;
update rpt_widget_interaccion set orden = 0 where orden is null;
update rpt_widget_interaccion set activo = true where activo is null;

create table if not exists rpt_tablero_detalle_widget
(
    id bigserial primary key
);

alter table rpt_tablero_detalle_widget
add column if not exists id_rpt_tablero_detalle bigint,
add column if not exists id_rpt_widget bigint,
add column if not exists id_rpt_widget_version bigint,
add column if not exists layout jsonb default '{}'::jsonb,
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists orden integer default 0,
add column if not exists activo boolean default true,
add column if not exists fecha_registro timestamp without time zone default now();

update rpt_tablero_detalle_widget set layout = '{}'::jsonb where layout is null;
update rpt_tablero_detalle_widget set configuracion = '{}'::jsonb where configuracion is null;
update rpt_tablero_detalle_widget set orden = 0 where orden is null;
update rpt_tablero_detalle_widget set activo = true where activo is null;
update rpt_tablero_detalle_widget set fecha_registro = now() where fecha_registro is null;

create table if not exists rpt_tablero_widget
(
    id bigserial primary key
);

alter table rpt_tablero_widget
add column if not exists id_rpt_tablero bigint,
add column if not exists id_rpt_widget bigint,
add column if not exists id_rpt_widget_version bigint,
add column if not exists layout jsonb default '{}'::jsonb,
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists orden integer default 0,
add column if not exists activo boolean default true,
add column if not exists fecha_registro timestamp without time zone default now();

update rpt_tablero_widget set layout = '{}'::jsonb where layout is null;
update rpt_tablero_widget set configuracion = '{}'::jsonb where configuracion is null;
update rpt_tablero_widget set orden = 0 where orden is null;
update rpt_tablero_widget set activo = true where activo is null;
update rpt_tablero_widget set fecha_registro = now() where fecha_registro is null;

create table if not exists rpt_widget_ejecucion
(
    id bigserial primary key
);

alter table rpt_widget_ejecucion
add column if not exists id_rpt_widget_version bigint,
add column if not exists id_rh_empleado bigint,
add column if not exists tipo varchar(20) default 'preview',
add column if not exists parametros jsonb default '{}'::jsonb,
add column if not exists exitoso boolean default false,
add column if not exists filas integer default 0,
add column if not exists tiempo_ms integer default 0,
add column if not exists mensaje varchar(500),
add column if not exists fecha_registro timestamp without time zone default now();

update rpt_widget_ejecucion set id_rh_empleado = 0 where id_rh_empleado is null;
update rpt_widget_ejecucion set tipo = 'preview' where tipo is null or tipo = '';
update rpt_widget_ejecucion set parametros = '{}'::jsonb where parametros is null;
update rpt_widget_ejecucion set exitoso = false where exitoso is null;
update rpt_widget_ejecucion set filas = 0 where filas is null;
update rpt_widget_ejecucion set tiempo_ms = 0 where tiempo_ms is null;
update rpt_widget_ejecucion set fecha_registro = now() where fecha_registro is null;

create table if not exists rpt_widget_plantilla
(
    id bigserial primary key
);

alter table rpt_widget_plantilla
add column if not exists codigo varchar(80),
add column if not exists nombre varchar(150),
add column if not exists descripcion varchar(500),
add column if not exists tipo_visualizacion varchar(30) default 'bar',
add column if not exists configuracion jsonb default '{}'::jsonb,
add column if not exists activo boolean default true,
add column if not exists orden integer default 0;

update rpt_widget_plantilla set codigo = 'plantilla_' || id::text where codigo is null or codigo = '';
update rpt_widget_plantilla set nombre = codigo where nombre is null or nombre = '';
update rpt_widget_plantilla set tipo_visualizacion = 'bar' where tipo_visualizacion is null or tipo_visualizacion = '';
update rpt_widget_plantilla set configuracion = '{}'::jsonb where configuracion is null;
update rpt_widget_plantilla set activo = true where activo is null;
update rpt_widget_plantilla set orden = 0 where orden is null;

alter table rpt_widget
alter column descripcion drop not null,
alter column modulo drop not null,
alter column etiquetas set default '[]'::jsonb,
alter column activo set default true,
alter column fecha_registro set default now(),
alter column fecha_actualizacion set default now();

alter table rpt_widget_version
alter column estado set default 'borrador',
alter column consulta_sql set default '',
alter column tipo_visualizacion set default 'table',
alter column visualizacion set default '{}'::jsonb,
alter column configuracion set default '{}'::jsonb,
alter column observaciones drop not null,
alter column checksum drop not null,
alter column id_rh_empleado_publicacion drop not null,
alter column fecha_registro set default now(),
alter column fecha_publicacion drop not null;

alter table rpt_widget_parametro
alter column clave set not null,
alter column tipo set default 'text',
alter column tipo_dato set default 'text',
alter column tipo_dato set not null,
alter column control set default 'text',
alter column tipo_control set default 'text',
alter column tipo_control set not null,
alter column requerido set default false,
alter column valor_default drop not null,
alter column configuracion set default '{}'::jsonb,
alter column orden set default 0,
alter column activo set default true;

alter table rpt_widget_columna
alter column tipo_jdbc drop not null,
alter column tipo_base_datos drop not null,
alter column clase_java drop not null,
alter column rol_semantico set default 'dimension',
alter column formato drop not null,
alter column configuracion set default '{}'::jsonb,
alter column orden set default 0,
alter column activo set default true;

alter table rpt_widget_interaccion
alter column evento set default 'pointClick',
alter column accion set default 'filter',
alter column campo_origen drop not null,
alter column destino_tipo drop not null,
alter column destino drop not null,
alter column configuracion set default '{}'::jsonb,
alter column orden set default 0,
alter column activo set default true;

alter table rpt_tablero_detalle_widget
alter column id_rpt_widget_version drop not null,
alter column layout set default '{}'::jsonb,
alter column configuracion set default '{}'::jsonb,
alter column orden set default 0,
alter column activo set default true,
alter column fecha_registro set default now();

alter table rpt_widget_ejecucion
alter column tipo set default 'preview',
alter column parametros set default '{}'::jsonb,
alter column exitoso set default false,
alter column filas set default 0,
alter column tiempo_ms set default 0,
alter column mensaje drop not null,
alter column fecha_registro set default now();

alter table rpt_widget_plantilla
alter column descripcion drop not null,
alter column tipo_visualizacion set default 'bar',
alter column configuracion set default '{}'::jsonb,
alter column activo set default true,
alter column orden set default 0;

create index if not exists ix_rpt_widget_modulo on rpt_widget(modulo);
create index if not exists ix_rpt_widget_version_widget_estado on rpt_widget_version(id_rpt_widget, estado);
create index if not exists ix_rpt_widget_parametro_version on rpt_widget_parametro(id_rpt_widget_version);
create index if not exists ix_rpt_widget_columna_version on rpt_widget_columna(id_rpt_widget_version);
create index if not exists ix_rpt_widget_interaccion_version on rpt_widget_interaccion(id_rpt_widget_version);
create index if not exists ix_rpt_tablero_detalle_widget_detalle on rpt_tablero_detalle_widget(id_rpt_tablero_detalle);
create index if not exists ix_rpt_tablero_widget_tablero on rpt_tablero_widget(id_rpt_tablero);
create index if not exists ix_rpt_widget_ejecucion_version_fecha on rpt_widget_ejecucion(id_rpt_widget_version, fecha_registro desc);

alter table rpt_widget_version add constraint ck_rpt_widget_version_estado
check (estado in ('borrador', 'publicado', 'archivado'));

alter table rpt_widget_parametro add constraint ck_rpt_widget_parametro_tipo
check (tipo in ('text', 'number', 'integer', 'decimal', 'date', 'date-range', 'boolean', 'select', 'multi-select'));

alter table rpt_widget_columna add constraint ck_rpt_widget_columna_rol
check (rol_semantico in ('dimension', 'medida', 'serie', 'fecha', 'valor', 'link', 'texto'));

do $$
begin
    if not exists (
        select 1 from pg_constraint
        where conname = 'uq_rpt_widget_codigo'
    ) then
        alter table rpt_widget add constraint uq_rpt_widget_codigo unique (codigo);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'uq_rpt_widget_version'
    ) then
        alter table rpt_widget_version add constraint uq_rpt_widget_version unique (id_rpt_widget, numero_version);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'uq_rpt_widget_parametro'
    ) then
        alter table rpt_widget_parametro add constraint uq_rpt_widget_parametro unique (id_rpt_widget_version, nombre);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'uq_rpt_widget_columna'
    ) then
        alter table rpt_widget_columna add constraint uq_rpt_widget_columna unique (id_rpt_widget_version, nombre);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'uq_rpt_tablero_detalle_widget'
    ) then
        alter table rpt_tablero_detalle_widget add constraint uq_rpt_tablero_detalle_widget unique (id_rpt_tablero_detalle, id_rpt_widget);
    end if;

    if not exists (
        select 1 from pg_constraint
        where conname = 'uq_rpt_tablero_widget'
    ) then
        alter table rpt_tablero_widget add constraint uq_rpt_tablero_widget unique (id_rpt_tablero, id_rpt_widget);
    end if;
end;
$$;

commit;
