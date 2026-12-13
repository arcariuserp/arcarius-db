/*
    catalogo de grupo de alumnos
    1	Grupo Unico

*/

create table pe_grupo(
	id bigserial primary key,
	descripcion varchar,
	id_pe_plan_estudio bigint constraint fk_id_pe_plan_estudio references pe_plan_estudio
);