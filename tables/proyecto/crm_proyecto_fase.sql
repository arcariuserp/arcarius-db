/*
    catalogo de fases de proyecto
*/


create table crm_proyecto_fase
(
	id bigserial
		constraint pk_id_crm_proyecto_fase
			primary key,
	descripcion varchar,
	texto text
);