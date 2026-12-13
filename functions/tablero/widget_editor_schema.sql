-- Arcarius SI Tablero - Widget Editor
-- Propuesta de modelo de datos para crear, versionar, publicar y asignar widgets.
-- No ejecutar sin validar primero contra la estructura real de rpt_tablero,
-- rpt_tablero_detalle y rh_empleado de cada cliente.

create table if not exists rpt_widget
(
    id bigserial primary key,
    codigo varchar(80) not null,
    nombre varchar(150) not null,
    descripcion varchar(500),
    modulo varchar(80),
    etiquetas jsonb not null default '[]'::jsonb,
    activo boolean not null default true,
    id_rh_empleado_creacion bigint not null,
    fecha_registro timestamp without time zone not null default now(),
    fecha_actualizacion timestamp without time zone not null default now(),
    constraint uq_rpt_widget_codigo unique (codigo)
);

create table if not exists rpt_widget_version
(
    id bigserial primary key,
    id_rpt_widget bigint not null references rpt_widget(id),
    numero_version integer not null,
    estado varchar(20) not null default 'borrador',
    consulta_sql text not null,
    tipo_visualizacion varchar(30) not null default 'table',
    visualizacion jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    observaciones varchar(500),
    checksum varchar(128),
    id_rh_empleado_creacion bigint not null,
    id_rh_empleado_publicacion bigint,
    fecha_registro timestamp without time zone not null default now(),
    fecha_publicacion timestamp without time zone,
    constraint uq_rpt_widget_version unique (id_rpt_widget, numero_version),
    constraint ck_rpt_widget_version_estado check (estado in ('borrador', 'publicado', 'archivado'))
);

create table if not exists rpt_widget_parametro
(
    id bigserial primary key,
    id_rpt_widget_version bigint not null references rpt_widget_version(id),
    clave varchar(80) not null,
    nombre varchar(80) not null,
    etiqueta varchar(150) not null,
    tipo varchar(30) not null,
    tipo_dato varchar(30) not null,
    control varchar(30) not null,
    tipo_control varchar(30) not null,
    requerido boolean not null default false,
    valor_default jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    constraint uq_rpt_widget_parametro unique (id_rpt_widget_version, nombre),
    constraint ck_rpt_widget_parametro_tipo check (tipo in ('text', 'number', 'integer', 'decimal', 'date', 'date-range', 'boolean', 'select', 'multi-select'))
);

create table if not exists rpt_widget_columna
(
    id bigserial primary key,
    id_rpt_widget_version bigint not null references rpt_widget_version(id),
    nombre varchar(120) not null,
    etiqueta varchar(150),
    tipo_jdbc integer,
    tipo_base_datos varchar(80),
    clase_java varchar(150),
    rol_semantico varchar(30) not null default 'dimension',
    formato varchar(30),
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    constraint uq_rpt_widget_columna unique (id_rpt_widget_version, nombre),
    constraint ck_rpt_widget_columna_rol check (rol_semantico in ('dimension', 'medida', 'serie', 'fecha', 'valor', 'link', 'texto'))
);

create table if not exists rpt_widget_interaccion
(
    id bigserial primary key,
    id_rpt_widget_version bigint not null references rpt_widget_version(id),
    evento varchar(30) not null default 'pointClick',
    accion varchar(30) not null,
    campo_origen varchar(120),
    destino_tipo varchar(30),
    destino varchar(250),
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    constraint ck_rpt_widget_interaccion_accion check (accion in ('filter', 'drilldown', 'detail', 'navigate'))
);

create table if not exists rpt_tablero_detalle_widget
(
    id bigserial primary key,
    id_rpt_tablero_detalle bigint not null references rpt_tablero_detalle(id),
    id_rpt_widget bigint not null references rpt_widget(id),
    id_rpt_widget_version bigint references rpt_widget_version(id),
    layout jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_detalle_widget unique (id_rpt_tablero_detalle, id_rpt_widget)
);

create table if not exists rpt_tablero_widget
(
    id bigserial primary key,
    id_rpt_tablero bigint not null references rpt_tablero(id),
    id_rpt_widget bigint not null references rpt_widget(id),
    id_rpt_widget_version bigint references rpt_widget_version(id),
    layout jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_widget unique (id_rpt_tablero, id_rpt_widget)
);

create table if not exists rpt_widget_ejecucion
(
    id bigserial primary key,
    id_rpt_widget_version bigint references rpt_widget_version(id),
    id_rh_empleado bigint not null,
    tipo varchar(20) not null,
    parametros jsonb not null default '{}'::jsonb,
    exitoso boolean not null,
    filas integer not null default 0,
    tiempo_ms integer not null default 0,
    mensaje varchar(500),
    fecha_registro timestamp without time zone not null default now(),
    constraint ck_rpt_widget_ejecucion_tipo check (tipo in ('preview', 'visor', 'validacion'))
);

create table if not exists rpt_widget_plantilla
(
    id bigserial primary key,
    codigo varchar(80) not null,
    nombre varchar(150) not null,
    descripcion varchar(500),
    tipo_visualizacion varchar(30) not null,
    configuracion jsonb not null default '{}'::jsonb,
    activo boolean not null default true,
    orden integer not null default 0,
    constraint uq_rpt_widget_plantilla_codigo unique (codigo)
);

create index if not exists ix_rpt_widget_modulo on rpt_widget(modulo);
create index if not exists ix_rpt_widget_version_widget_estado on rpt_widget_version(id_rpt_widget, estado);
create index if not exists ix_rpt_tablero_detalle_widget_detalle on rpt_tablero_detalle_widget(id_rpt_tablero_detalle);
create index if not exists ix_rpt_tablero_widget_tablero on rpt_tablero_widget(id_rpt_tablero);
create index if not exists ix_rpt_widget_ejecucion_version_fecha on rpt_widget_ejecucion(id_rpt_widget_version, fecha_registro desc);
