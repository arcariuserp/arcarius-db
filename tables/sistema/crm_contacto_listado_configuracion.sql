/*
    Configuracion persistente de listados por usuario.
    El modulo identifica el listado funcional y configuracion conserva columnas,
    orden, anchos y futuras preferencias en formato JSONB.
*/
create table if not exists crm_contacto_listado_configuracion
(
    id bigserial primary key,
    id_rh_empleado bigint not null
        references rh_empleado (id),
    modulo varchar(100) not null,
    configuracion jsonb not null default '{"columnas":[]}'::jsonb,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    fecha_actualizacion timestamp without time zone not null default now(),
    constraint uq_crm_contacto_listado_configuracion_usuario_modulo
        unique (id_rh_empleado, modulo)
);

create index if not exists ix_crm_contacto_listado_configuracion_usuario
    on crm_contacto_listado_configuracion (id_rh_empleado, activo);
