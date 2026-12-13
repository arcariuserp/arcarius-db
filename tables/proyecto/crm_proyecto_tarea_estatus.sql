/*
    historial de estatus de las tareas de los proyectos
*/

create table crm_proyecto_tarea_estatus
(
	id bigserial
		primary key,
	id_crm_proyecto_tarea bigint not null
		constraint fk_crm_proyecto_tarea
			references crm_proyecto_tarea,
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