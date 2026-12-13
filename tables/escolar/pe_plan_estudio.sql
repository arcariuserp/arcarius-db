/*
	Catalogo de planes de estudio, relacionados con las escuelas y carreras, cada plan de estudio puede tener un reporte de encabezado para su impresion
	Periodicidad: 1	Anual
				2	Semestral
				3	Cuatrimestral
				4	Trimestral
				5	Bimestral
*/

create table pe_plan_estudio(
	id bigserial primary key,
	descripcion varchar,
	id_pe_escuela bigint not null constraint fk_id_pe_escuela references pe_escuela (id),
	id_pe_carrera bigint not null constraint fk_id_pe_carrera references pe_carrera (id),
	id_pe_periodicidad bigint constraint fk_id_pe_periodicidad references pe_periodicidad (id),
	clave varchar,
	registro varchar,
	rvoe varchar,
	id_rpt_encabezado bigint references rpt_encabezado (id)		-- id de reporte para impresion del plan de estudios
);