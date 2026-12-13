/*
    catalogo de tipos de proyecto
*/

create table crm_proyecto_tipo
(
	id bigserial
		constraint pk_id_crm_proyecto_tipo
			primary key,
	descripcion varchar
);