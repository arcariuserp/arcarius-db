/*
Tabla de referencia para permisos sobre los precios de productos.
*/

create table rh_empleado_inv_precio(
	id bigserial
		primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id) match full,
	id_inv_precio bigint not null
		constraint fk_id_inv_precio
			references inv_precio (id) match full
);