/*
tabla seguimiento de tramites para activos fijos
*/

create table if not exists con_activo_tramite(
	id bigserial primary key,
	id_con_activo bigint not null references con_activo,
	id_proveedor bigint references proveedor(id),
	fecha_inicial date,
	fecha_final date,
	folio varchar,
	observaciones varchar
);