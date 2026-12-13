/*
	Tabla catalogo de equipos a los cuales se les da servicios de mantenimiento o repacion.
	Estos equipo se pueden relacionar a los documentos de venta como son las cotizaciones o remisiones para conocer en su momento; que equipos hemos reparado y que equipo tiene el cliente a los cuale se les hadado algun tipo de servicio.
*/

create table tal_equipo(
	id bigserial primary key,
	descripcion varchar,
	id_tal_equipo_clasifica bigint not null constraint fk_id_tal_equipo_clasifica references tal_equipo_clasifica (id),
	id_rh_empleado bigint references rh_empleado
);