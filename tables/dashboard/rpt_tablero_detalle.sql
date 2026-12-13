-- Tabla: rpt_tablero_detalle
-- Módulo: Dashboard
-- Propósito: Define cada widget, indicador, tabla o gráfico de un tablero.
-- Estado: EJEMPLO PARCIAL. Completar con el DDL real.

create table rpt_tablero_detalle
(
	id bigserial primary key,
	id_rpt_tablero bigint not null references rpt_tablero (id),
	configuracion jsonb default '{}'::jsonb not null,
	layout jsonb default '{}'::jsonb not null,
	permite_interaccion boolean default false not null,
	permite_exportar boolean default true not null,
	permite_pantalla_completa boolean default true not null,
	cache_segundos integer default 0 not null,
	carga_individual boolean default true not null
);