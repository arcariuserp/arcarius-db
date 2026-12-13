/*
tabla de referencia entre empleados y almacenes, para saber a que almacenes tiene acceso cada empleado
*/

create table rh_empleado_almacen(
	id bigserial primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id) match full,
	id_inv_almacen bigint not null
		constraint fk_id_inv_almacen
			references inv_almacen match full
);
