/*
    Actividades de las tareas del proyectos
*/

create table crm_proyecto_actividad
(
	id bigserial
		constraint pk_id_crm_proyecto_actividad
			primary key,
	descripcion varchar,
	id_crm_proyecto_tarea bigint
		constraint fk_id_crm_proyecto_tarea
			references crm_proyecto_tarea,
	fecha_inicial date,
	fecha_final date,
	horas numeric,
	avance numeric,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_crm_actividad_estatus bigint
		constraint fk_id_crm_actividad_estatus
			references crm_actividad_estatus (id),
	observaciones text,
	horas_real numeric default 0.0,
	costo numeric default 0.00
);