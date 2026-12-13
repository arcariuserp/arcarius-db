/*
tabla de referencia entre empleados y clasificaciones, para saber a que clasificaciones tiene acceso cada empleado.
*/

create table rh_empleado_clasificacion(
	id bigserial
		primary key,
	id_rh_empleado bigint not null
		references rh_empleado (id),
	id_rh_clasificacion bigint not null
		references rh_clasificacion (id),
	constraint uk_rh_empleado_clasificacion
		unique (id_rh_empleado, id_rh_clasificacion)
);