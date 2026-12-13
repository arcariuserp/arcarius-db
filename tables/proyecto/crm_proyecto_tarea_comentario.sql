/*
    Comentarios por tarea de proyecto
*/

create table crm_proyecto_tarea_comentario
(
	id bigserial
		constraint pk_id_crm_proyecto_tarea_comentario
			primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now(),
	id_crm_proyecto_tarea bigint
		constraint fk_id_crm_proyecto_tarea
			references crm_proyecto_tarea,
	comentario text,
	leido boolean default false
);