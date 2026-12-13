-- Tabla: rpt_tablero_detalle_filtro
-- Módulo: Dashboard dinámico
-- Propósito: Relaciona widgets con los filtros que pueden afectarlos.
-- Estado: PROPUESTA.

create table if not exists rpt_tablero_detalle_filtro
(
    id bigserial primary key,
    id_rpt_tablero_detalle bigint not null references rpt_tablero_detalle(id),
    id_rpt_tablero_filtro bigint not null references rpt_tablero_filtro(id),
    nombre_parametro varchar(80) not null,
    obligatorio boolean not null default false,
    refrescar_automaticamente boolean not null default true,
    configuracion jsonb not null default '{}'::jsonb,
    fecha_registro timestamp without time zone not null default now(),
    constraint uq_rpt_tablero_detalle_filtro unique
    (
        id_rpt_tablero_detalle,
        id_rpt_tablero_filtro
    )
);
