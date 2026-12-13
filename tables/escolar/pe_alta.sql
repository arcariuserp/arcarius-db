/*
	Alta de alumnos en planes de estudio
*/

create table pe_alta(
	id bigserial constraint pk_pe_alta primary key,
	id_pe_plan_estudio bigint not null constraint fk_id_pe_plan_estudio references pe_plan_estudio (id),
	id_pe_alumno bigint not null constraint fk_id_pe_alumno references pe_alumno (id),
	fecha_registro timestamp default CURRENT_TIMESTAMP,
	id_rh_empleado_registro bigint references rh_empleado (id)
);