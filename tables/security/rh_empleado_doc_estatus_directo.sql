/*
Comnfiguracion para cambios de estatus directos sobre determinados documentos.
Esta configruación es utilizada dentro de un modulo el cual por medio de escaner identifica el ID del documento y el tipo de documento, para poder realizar un cambio de estatus directo sobre el mismo.
*/

create table rh_empleado_doc_estatus_directo(
	id bigserial primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_doc_estatus bigint not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_doc_tipo bigint not null
		constraint fk_id_doc_tipo
			references doc_tipo,
	funcion text
);