/*
tabla de referencia entre empleados y membresias, para saber a que clasificaciones de membresias tiene acceso cada empleado.
*/

create table rh_empleado_clb_membresia_clasifica
(
	id bigserial
		primary key,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_clb_membresia_clasifica bigint
		constraint fk_id_clb_membresia_clasifica
			references clb_membresia_clasifica (id)
);