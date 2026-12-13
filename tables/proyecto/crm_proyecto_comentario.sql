/*
    Comentarios de los proyectos
*/


create table crm_proyecto_comentario
(
	id bigserial
		primary key,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now(),
	comentario text,
	leido boolean default false
);