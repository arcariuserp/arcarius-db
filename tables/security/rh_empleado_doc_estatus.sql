/*
Configuración para tener permisos de cambios de estatus sobre determinados documentos.
*/

create table rh_empleado_doc_estatus
(
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	id_doc_estatus bigint not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_doc_tipo bigint not null
		constraint fk_id_doc_tipo
			references doc_tipo
);