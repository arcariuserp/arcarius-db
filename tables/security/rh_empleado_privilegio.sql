/*
tabla que relaciona los privilegios con los empleados, indicando si el privilegio está permitido o no para el empleado.
*/

create table rh_empleado_privilegio(
	id_rh_empleado bigint not null constraint fk_id_rh_empleado references rh_empleado (id),
	id_rh_privilegio bigint not null constraint fk_id_rh_privilegio references rh_privilegio (id),
	permitido boolean default false not null,
	id bigserial primary key
);