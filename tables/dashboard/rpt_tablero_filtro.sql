-- Tabla: rpt_tablero_filtro
-- Módulo: Dashboard dinámico
-- Propósito: Define filtros configurables disponibles para un tablero.
-- Estado: PROPUESTA.

create table if not exists rpt_tablero_filtro
(
    id bigserial primary key,
    id_rpt_tablero bigint not null references rpt_tablero(id),
    clave varchar(80) not null,
    descripcion varchar(150) not null,
    tipo varchar(30) not null,
    orden integer not null default 0,
    requerido boolean not null default false,
    visible boolean not null default true,
    valor_inicial jsonb,
    configuracion jsonb not null default '{}'::jsonb,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_filtro unique (id_rpt_tablero, clave),
    constraint ck_rpt_tablero_filtro_tipo check
    (
        tipo in
        (
            'date', 'date-range', 'select', 'multi-select',
            'number', 'text', 'boolean', 'year', 'month'
        )
    )
); F