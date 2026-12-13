-- Tabla: rpt_tablero_interaccion
-- Módulo: Dashboard dinámico
-- Propósito: Configura filtros cruzados, drill-down, drill-through y navegación.
-- Estado: PROPUESTA.

create table if not exists rpt_tablero_interaccion
(
    id bigserial primary key,
    id_rpt_tablero bigint not null references rpt_tablero(id),
    id_widget_origen bigint not null references rpt_tablero_detalle(id),
    id_widget_destino bigint references rpt_tablero_detalle(id),
    evento varchar(30) not null default 'pointClick',
    accion varchar(30) not null,
    campo_origen varchar(100),
    clave_filtro_destino varchar(80),
    configuracion jsonb not null default '{}'::jsonb,
    orden integer not null default 0,
    activo boolean not null default true,
    fecha_registro timestamp without time zone not null default now(),
    constraint ck_rpt_tablero_interaccion_accion check
    (
        accion in ('filter', 'drilldown', 'detail', 'navigate')
    )
);