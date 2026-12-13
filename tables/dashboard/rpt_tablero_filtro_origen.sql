-- Tabla: rpt_tablero_filtro_origen
-- Módulo: Dashboard dinámico
-- Propósito: Catalogos o consultas para llenar filtros select/multi-select
-- Estado: PROPUESTA.

create table if not exists rpt_tablero_filtro_origen
(
    id bigserial primary key,
    id_rpt_tablero_filtro bigint not null references rpt_tablero_filtro(id),
    tipo_origen varchar(20) not null,
    consulta_sql text,
    endpoint varchar(500),
    campo_valor varchar(80) not null default 'id',
    campo_descripcion varchar(80) not null default 'descripcion',
    parametros jsonb not null default '{}'::jsonb,
    cache_segundos integer not null default 300,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_filtro_origen unique (id_rpt_tablero_filtro),
    constraint ck_rpt_tablero_filtro_origen_tipo check
    (
        tipo_origen in ('sql', 'endpoint', 'estatico')
    ),
    constraint ck_rpt_tablero_filtro_origen_contenido check
    (
        (tipo_origen = 'sql' and consulta_sql is not null)
        or (tipo_origen = 'endpoint' and endpoint is not null)
        or (tipo_origen = 'estatico')
    )
);