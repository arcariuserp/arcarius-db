/*
tabla de referencia para permisos sobre el catalogo de productos.
*/

create table rh_empleado_inv_catalogo
(
	id bigserial
		primary key,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_inv_catalogo bigint
		constraint fk_id_inv_catalogo
			references inv_catalogo (id)
);