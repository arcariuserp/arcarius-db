/*
    historial de cambios de estatus de los proyectos
*/


create table crm_proyecto_estatus
(
	id bigserial
		primary key,
	id_crm_proyecto bigint not null
		constraint fk_crm_proyecto
			references crm_proyecto,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now() not null,
	descripcion varchar,
	referencia varchar,
	id_doc_estatus_causa bigint
		constraint fk_id_doc_estatus_causa
			references doc_estatus_causa (id)
);