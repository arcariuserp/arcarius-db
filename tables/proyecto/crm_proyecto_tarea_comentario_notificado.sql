/*
    Tabla notificaciones de los comentarios de las tareas de los proyectos
*/


create table crm_proyecto_tarea_comentario_notificado
(
	id bigserial
		primary key,
	id_crm_proyecto_tarea_comentario bigint
		constraint crm_proyecto_tarea_comentario_id_crm_proyecto_tarea_coment_fkey
			references crm_proyecto_tarea_comentario,
	id_rh_empleado bigint
		references rh_empleado,
	entregado timestamp,
	leido timestamp
);