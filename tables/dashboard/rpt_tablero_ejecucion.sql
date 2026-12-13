-- Tabla: rpt_tablero_interaccion
-- Módulo: Dashboard dinámico
-- Propósito: Registro opcional de ejecucion para diagnostico y optimizacion
-- Estado: PROPUESTA.

create table if not exists rpt_tablero_ejecucion
(
    id bigserial primary key,
    id_rpt_tablero bigint not null references rpt_tablero(id),
    id_rpt_tablero_detalle bigint references rpt_tablero_detalle(id),
    id_rh_empleado bigint references rh_empleado(id),
    filtros jsonb not null default '{}'::jsonb,
    duracion_ms integer,
    cantidad_registros integer,
    exitoso boolean not null default true,
    mensaje_error text,
    fecha_registro timestamp without time zone not null default now()
);
