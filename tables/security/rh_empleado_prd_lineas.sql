/*
tabla de referencia entre empleados y lineas de produccion
*/

create table rh_empleado_prd_lineas(
	id bigserial primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_prd_lineas bigint not null
		constraint fk_id_prd_lineas
			references prd_lineas (id),
	unique (id_rh_empleado, id_prd_lineas)
);