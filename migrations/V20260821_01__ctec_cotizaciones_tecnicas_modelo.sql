-- CTEC: modelo base para cotizaciones tecnicas de SD Ventas.
-- Identificador del desarrollo: CTEC.
-- Compatibilidad: PostgreSQL 13 o superior.
--
-- La cotizacion conserva como fuentes maestras a doc_venta_encabezado y
-- doc_venta_detalle. Ninguna tabla CTEC duplica estatus, cantidades, precios,
-- descuentos, impuestos ni totales del documento de venta.

begin;

create table public.doc_venta_propuesta_plantilla
(
    id bigserial primary key,
    codigo varchar(80) not null,
    descripcion varchar(300) not null,
    activo boolean not null default true,
    contenido_configuracion jsonb not null default '{}'::jsonb,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_propuesta_plantilla_codigo unique (codigo),
    constraint ck_doc_venta_propuesta_plantilla_configuracion
        check (jsonb_typeof(contenido_configuracion) = 'object')
);

create table public.doc_venta_propuesta_plantilla_seccion
(
    id bigserial primary key,
    id_doc_venta_propuesta_plantilla bigint not null
        references public.doc_venta_propuesta_plantilla (id),
    codigo varchar(60) not null,
    titulo varchar(300) not null,
    orden integer not null,
    visible boolean not null default true,
    obligatorio boolean not null default false,
    contenido_base jsonb,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_propuesta_plantilla_seccion_codigo
        unique (id_doc_venta_propuesta_plantilla, codigo),
    constraint uq_doc_venta_propuesta_plantilla_seccion_orden
        unique (id_doc_venta_propuesta_plantilla, orden),
    constraint ck_doc_venta_propuesta_plantilla_seccion_orden
        check (orden > 0),
    constraint ck_doc_venta_propuesta_plantilla_seccion_contenido
        check (
            contenido_base is null
            or jsonb_typeof(contenido_base) in ('object', 'array')
        )
);

-- Habilitacion explicita por tipo de documento. No se siembran IDs porque cada
-- base de cliente puede utilizar tipos de cotizacion diferentes.
create table public.doc_venta_propuesta_doc_tipo
(
    id bigserial primary key,
    id_doc_tipo bigint not null references public.doc_tipo (id),
    activo boolean not null default true,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_propuesta_doc_tipo unique (id_doc_tipo)
);

create table public.doc_venta_propuesta
(
    id bigserial primary key,
    id_doc_venta_encabezado bigint not null
        references public.doc_venta_encabezado (id),
    id_doc_venta_propuesta_plantilla bigint
        references public.doc_venta_propuesta_plantilla (id),
    tipo varchar(30) not null default 'TECNICO_COMERCIAL',
    titulo varchar(500),
    asunto varchar(500),
    revision_actual integer not null default 0,
    fecha_emision timestamp,
    fecha_vigencia date,
    id_rh_empleado_responsable bigint references public.rh_empleado (id),
    observaciones text,
    requiere_nueva_revision boolean not null default false,
    version integer not null default 1,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_propuesta_encabezado
        unique (id_doc_venta_encabezado),
    constraint ck_doc_venta_propuesta_tipo
        check (tipo in ('COMERCIAL', 'TECNICO_COMERCIAL', 'PROYECTO')),
    constraint ck_doc_venta_propuesta_revision
        check (revision_actual >= 0),
    constraint ck_doc_venta_propuesta_version
        check (version > 0)
);

create table public.doc_venta_propuesta_seccion
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references public.doc_venta_propuesta (id),
    codigo varchar(60) not null,
    titulo varchar(300) not null,
    orden integer not null,
    visible boolean not null default true,
    obligatorio boolean not null default false,
    contenido jsonb,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_propuesta_seccion_codigo
        unique (id_doc_venta_propuesta, codigo),
    constraint uq_doc_venta_propuesta_seccion_orden
        unique (id_doc_venta_propuesta, orden),
    constraint ck_doc_venta_propuesta_seccion_orden
        check (orden > 0),
    constraint ck_doc_venta_propuesta_seccion_contenido
        check (
            contenido is null
            or jsonb_typeof(contenido) in ('object', 'array')
        )
);

create table public.doc_venta_detalle_propuesta
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references public.doc_venta_propuesta (id),
    id_doc_venta_detalle bigint not null
        references public.doc_venta_detalle (id),
    titulo varchar(500),
    orden integer not null default 1,
    incluir_en_propuesta boolean not null default true,
    incluir_ficha_tecnica boolean not null default false,
    descripcion_tecnica jsonb,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_detalle_propuesta_detalle
        unique (id_doc_venta_detalle),
    constraint uq_doc_venta_detalle_propuesta_orden
        unique (id_doc_venta_propuesta, orden),
    constraint ck_doc_venta_detalle_propuesta_orden
        check (orden > 0),
    constraint ck_doc_venta_detalle_propuesta_descripcion
        check (
            descripcion_tecnica is null
            or jsonb_typeof(descripcion_tecnica) in ('object', 'array')
        )
);

create table public.doc_venta_detalle_propuesta_especificacion
(
    id bigserial primary key,
    id_doc_venta_detalle_propuesta bigint not null
        references public.doc_venta_detalle_propuesta (id),
    seccion varchar(200),
    campo varchar(250) not null,
    valor text not null,
    unidad varchar(80),
    orden integer not null default 1,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint ck_doc_venta_detalle_propuesta_especificacion_orden
        check (orden > 0)
);

-- PostgreSQL 13 no soporta UNIQUE NULLS NOT DISTINCT. COALESCE evita duplicar
-- una especificacion cuando seccion es NULL.
create unique index uq_doc_venta_detalle_propuesta_especificacion
    on public.doc_venta_detalle_propuesta_especificacion
    (id_doc_venta_detalle_propuesta, coalesce(seccion, ''), campo);

create table public.doc_venta_propuesta_condicion_pago
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references public.doc_venta_propuesta (id),
    descripcion varchar(500) not null,
    porcentaje numeric(7,4),
    importe numeric(18,6),
    orden integer not null,
    observaciones text,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint uq_doc_venta_propuesta_condicion_pago_orden
        unique (id_doc_venta_propuesta, orden),
    constraint ck_doc_venta_propuesta_condicion_pago_orden
        check (orden > 0),
    constraint ck_doc_venta_propuesta_condicion_pago_valor
        check (num_nonnulls(porcentaje, importe) = 1),
    constraint ck_doc_venta_propuesta_condicion_pago_porcentaje
        check (porcentaje is null or porcentaje > 0 and porcentaje <= 100),
    constraint ck_doc_venta_propuesta_condicion_pago_importe
        check (importe is null or importe > 0)
);

create table public.doc_venta_propuesta_version
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references public.doc_venta_propuesta (id),
    revision integer not null,
    fecha_emision timestamp not null default current_timestamp,
    id_rh_empleado_emision bigint not null references public.rh_empleado (id),
    snapshot jsonb not null,
    hash_documento varchar(128) not null,
    constraint uq_doc_venta_propuesta_version_revision
        unique (id_doc_venta_propuesta, revision),
    constraint ck_doc_venta_propuesta_version_revision
        check (revision >= 0),
    constraint ck_doc_venta_propuesta_version_snapshot
        check (jsonb_typeof(snapshot) = 'object'),
    constraint ck_doc_venta_propuesta_version_hash
        check (length(trim(hash_documento)) > 0)
);

create table public.doc_venta_propuesta_archivo
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references public.doc_venta_propuesta (id),
    id_doc_venta_detalle bigint
        references public.doc_venta_detalle (id) on delete set null,
    id_doc_venta_propuesta_version bigint
        references public.doc_venta_propuesta_version (id),
    tipo varchar(30) not null,
    nombre_archivo varchar(500) not null,
    mime_type varchar(150) not null,
    extension varchar(30),
    tamanio_bytes bigint not null,
    archivo bytea not null,
    hash_archivo varchar(128),
    orden integer not null default 1,
    visible_en_pdf boolean not null default true,
    activo boolean not null default true,
    fecha_registro timestamp not null default current_timestamp,
    id_rh_empleado_registro bigint references public.rh_empleado (id),
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint references public.rh_empleado (id),
    constraint ck_doc_venta_propuesta_archivo_tipo
        check (tipo in ('IMAGEN', 'PLANO', 'ANEXO', 'PDF_EMITIDO')),
    constraint ck_doc_venta_propuesta_archivo_tamanio
        check (tamanio_bytes > 0 and octet_length(archivo) = tamanio_bytes),
    constraint ck_doc_venta_propuesta_archivo_orden
        check (orden > 0),
    constraint ck_doc_venta_propuesta_archivo_pdf_version
        check (tipo <> 'PDF_EMITIDO' or id_doc_venta_propuesta_version is not null),
    constraint ck_doc_venta_propuesta_archivo_pdf_detalle
        check (tipo <> 'PDF_EMITIDO' or id_doc_venta_detalle is null),
    constraint ck_doc_venta_propuesta_archivo_pdf_mime
        check (tipo <> 'PDF_EMITIDO' or lower(mime_type) = 'application/pdf'),
    constraint ck_doc_venta_propuesta_archivo_pdf_hash
        check (
            tipo <> 'PDF_EMITIDO'
            or length(trim(coalesce(hash_archivo, ''))) > 0
        )
);

-- La bitacora de envios se separa de la version para que la version emitida
-- permanezca inmutable y sea posible registrar mas de un intento o medio.
create table public.doc_venta_propuesta_version_envio
(
    id bigserial primary key,
    id_doc_venta_propuesta_version bigint not null
        references public.doc_venta_propuesta_version (id),
    fecha_envio timestamp not null default current_timestamp,
    id_rh_empleado_envio bigint not null references public.rh_empleado (id),
    medio_envio varchar(30) not null,
    destinatarios jsonb,
    exitoso boolean not null default true,
    respuesta text,
    constraint ck_doc_venta_propuesta_version_envio_medio
        check (medio_envio in ('CORREO', 'WHATSAPP', 'DESCARGA', 'PORTAL')),
    constraint ck_doc_venta_propuesta_version_envio_destinatarios
        check (
            destinatarios is null
            or jsonb_typeof(destinatarios) = 'array'
        )
);

create index ix_doc_venta_propuesta_plantilla_seccion
    on public.doc_venta_propuesta_plantilla_seccion
    (id_doc_venta_propuesta_plantilla, orden);

create index ix_doc_venta_propuesta_seccion
    on public.doc_venta_propuesta_seccion (id_doc_venta_propuesta, orden);

create index ix_doc_venta_detalle_propuesta_propuesta
    on public.doc_venta_detalle_propuesta (id_doc_venta_propuesta, orden);

create index ix_doc_venta_detalle_propuesta_especificacion_orden
    on public.doc_venta_detalle_propuesta_especificacion
    (id_doc_venta_detalle_propuesta, orden);

create index ix_doc_venta_propuesta_condicion_pago
    on public.doc_venta_propuesta_condicion_pago (id_doc_venta_propuesta, orden);

create index ix_doc_venta_propuesta_version
    on public.doc_venta_propuesta_version (id_doc_venta_propuesta, revision desc);

create index ix_doc_venta_propuesta_archivo
    on public.doc_venta_propuesta_archivo (id_doc_venta_propuesta, orden)
    where activo;

create index ix_doc_venta_propuesta_archivo_detalle
    on public.doc_venta_propuesta_archivo (id_doc_venta_detalle)
    where id_doc_venta_detalle is not null and activo;

create index ix_doc_venta_propuesta_archivo_version
    on public.doc_venta_propuesta_archivo (id_doc_venta_propuesta_version)
    where id_doc_venta_propuesta_version is not null;

create unique index uq_doc_venta_propuesta_archivo_pdf_version
    on public.doc_venta_propuesta_archivo (id_doc_venta_propuesta_version)
    where tipo = 'PDF_EMITIDO';

create index ix_doc_venta_propuesta_version_envio
    on public.doc_venta_propuesta_version_envio
    (id_doc_venta_propuesta_version, fecha_envio desc);

comment on table public.doc_venta_propuesta is
    'CTEC: complemento tecnico de una cotizacion; el estatus permanece en doc_venta_encabezado.';
comment on table public.doc_venta_propuesta_doc_tipo is
    'CTEC: tipos de documento de venta que habilitan la pestaña Propuesta tecnica.';
comment on column public.doc_venta_propuesta.id_doc_venta_encabezado is
    'CTEC: identificador maestro del documento de venta.';
comment on column public.doc_venta_propuesta.requiere_nueva_revision is
    'CTEC: indica cambios posteriores a la ultima version emitida.';
comment on table public.doc_venta_detalle_propuesta is
    'CTEC: configuracion documental por partida sin duplicar valores financieros.';
comment on table public.doc_venta_propuesta_version is
    'CTEC: snapshot inmutable de una revision formal emitida.';
comment on table public.doc_venta_propuesta_archivo is
    'CTEC: imagenes, planos, anexos y PDF emitido almacenados en PostgreSQL bytea.';
comment on table public.doc_venta_propuesta_version_envio is
    'CTEC: bitacora append-only de envios y descargas de versiones emitidas.';

commit;
