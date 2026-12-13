-- Tabla: rpt_tablero_interaccion
-- Módulo: Dashboard dinámico
-- Propósito: Vistas personalizadas guardadas por usuario
-- Estado: PROPUESTA.

create table if not exists rpt_tablero_usuario_vista
(
    id bigserial primary key,
    id_rpt_tablero bigint not null references rpt_tablero(id),
    id_rh_empleado bigint not null references rh_empleado(id),
    nombre varchar(150) not null,
    descripcion varchar(500),
    filtros jsonb not null default '{}'::jsonb,
    layout jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    predeterminada boolean not null default false,
    compartida boolean not null default false,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    fecha_actualizacion timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_usuario_vista unique
    (
        id_rpt_tablero,
        id_rh_empleado,
        nombre
    )
);