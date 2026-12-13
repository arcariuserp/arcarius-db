/*
Configuiración para que los usuarios puedan ver los documentos que tiene estos estatus.
este es muy utilizado para un perfil auditor, el cual puede ver los documentos con los estatus a que tiene permiso.
*/

create table rh_empleado_doc_estatus_visible
(
	id bigserial
		primary key,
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