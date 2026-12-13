/*
tabla de referencia entre empleados y departamentos, para saber a que departamentos tiene acceso cada empleado.
*/

create table rh_empleado_departamento(
	id bigserial primary key,
	id_rh_empleado bigint not null constraint fk_id_rh_empleado references rh_empleado (id) match full,
	id_rh_departamento bigint not null constraint fk_id_rh_departamento references rh_departamento (id) match full,
	constraint uk_rh_empleado_departamento unique (id_rh_empleado, id_rh_departamento)
);