/*
    Listado de comentarios notificados a los empleados
*/

create table crm_proyecto_actividad_comentario_notificado
(
	id bigserial
		primary key,
	id_crm_proyecto_actividad_comentario bigint
		constraint crm_proyecto_actividad_coment_id_crm_proyecto_actividad_co_fkey
			references crm_proyecto_actividad_comentario (id),
	id_rh_empleado bigint
		constraint crm_proyecto_actividad_comentario_notificad_id_rh_empleado_fkey
			references rh_empleado,
	entregado timestamp,
	leido timestamp
);