-- Tabla: rpt_tablero_interaccion
-- Módulo: Dashboard dinámico
-- Propósito: Configuracion especifica por widget dentro de una vista de usuario
-- Estado: PROPUESTA.


create table if not exists rpt_tablero_usuario_vista_widget
(
    id bigserial primary key,
    id_rpt_tablero_usuario_vista bigint not null
        references rpt_tablero_usuario_vista(id) on delete cascade,
    id_rpt_tablero_detalle bigint not null references rpt_tablero_detalle(id),
    visible boolean not null default true,
    orden integer,
    columnas integer,
    filas integer,
    filtros_locales jsonb not null default '{}'::jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_usuario_vista_widget unique
    (
        id_rpt_tablero_usuario_vista,
        id_rpt_tablero_detalle
    ),
    constraint ck_rpt_tablero_usuario_vista_widget_columnas check
    (
        columnas is null or columnas between 1 and 12
    ),
    constraint ck_rpt_tablero_usuario_vista_widget_filas check
    (
        filas is null or filas > 0
    )
);