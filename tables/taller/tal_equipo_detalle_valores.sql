/*
	Tabla que almacen la información de los campos dinamicos
*/


create table tal_equipo_detalle_valores(
	id bigserial primary key,
	id_tal_equipo bigint not null constraint fk_id_tal_equipo references tal_equipo match full,
	id_tal_equipo_detalle bigint not null constraint fk_id_tal_equipo_detalle references tal_equipo_detalle match full,
	id_tal_equipo_detalle_opciones bigint constraint fk_id_tal_equipo_detalle_opciones references tal_equipo_detalle_opciones (id) match full,
	numerico numeric,
	texto varchar,
	fecha date,
	observaciones varchar,
	id_tal_equipo_opciones bigint references tal_equipo_opciones (id)
);
