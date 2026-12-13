/*
	Tabla para el registro de las inscripciones de los alumnos en los diferentes ciclos escolares.
*/


create table pe_inscripcion(
	id bigserial constraint id primary key,
	id_pe_ciclo_escolar bigint not null constraint fk_id_pe_ciclo_escolar references pe_ciclo_escolar,
	fecha date,
	id_pe_alta bigint constraint fk_id_pe_alta references pe_alta,
	id_pe_periodo bigint constraint fk_id_pe_periodo references pe_periodo,
	id_pe_grupo bigint constraint fk_id_pe_grupo references pe_grupo (id),
	id_pe_salon bigint constraint fk_id_pe_salon references pe_salon (id)
);