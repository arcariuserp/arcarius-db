/*
    Comentarios de las actividades de los proyectos
*/


create table crm_proyecto_actividad_comentario
(
	id bigserial
		constraint pk_id_crm_proyecto_actividad_comentario
			primary key,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now(),
	id_crm_proyecto_actividad bigint
		constraint fk_id_crm_proyecto_actividad
			references crm_proyecto_actividad,
	comentario text,
	leido boolean default false
);