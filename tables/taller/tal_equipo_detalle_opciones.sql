/*
	tabla para crear opciones de respuesta cuando los datos dinamicos requieran respuestas por medio de opciones
*/

create table tal_equipo_detalle_opciones(
	id bigserial primary key,
	id_tal_equipo_detalle bigint not null constraint fk_id_tal_equipo_detalle references tal_equipo_detalle,
	id_tal_equipo_opciones bigint not null constraint fk_id_tal_equipo_opciones references tal_equipo_opciones (id)
);