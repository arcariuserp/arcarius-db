/*
    tabla de referencia para relacionar los consultas con los empleados, de esta manera se puede controlar que consultas puede ejecutar cada empleado.
*/

create table rpt_consultor_empleado(
	id bigserial primary key,
	id_rh_empleado bigint not null constraint fk_id_rh_empleado references rh_empleado match full,
	id_rpt_consultor bigint not null constraint fk_id_rpt_consultor references rpt_consultor match full
);