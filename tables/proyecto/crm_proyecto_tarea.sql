/*
    Listado de tareas de los proyectos
*/

create table crm_proyecto_tarea
(
	id bigserial
		constraint pk_id_crm_proyecto_tarea
			primary key,
	descripcion varchar,
	id_crm_tarea bigint
		constraint fk_id_crm_tarea
			references crm_tarea (id),
	id_crm_proyecto_fase bigint
		constraint fk_id_crm_proyecto_fase
			references crm_proyecto_fase,
	id_crm_prioridad bigint
		constraint fk_id_crm_prioridad
			references crm_prioridad (id),
	fecha_inicial timestamp,
	fecha_final timestamp,
	horas numeric,
	avance numeric,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id_crm_actividad_estatus bigint
		constraint fk_id_crm_actividad_estatus
			references crm_actividad_estatus (id),
	observaciones text,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	entregables text,
	fecha_finaliza date,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	id_crm_proyecto_tarea bigint
		constraint fk_id_crm_proyecto_tarea
			references crm_proyecto_tarea,
	predecesor varchar default ''::character varying,
	fecha_inicial_base timestamp,
	fecha_final_base timestamp,
	presupuesto numeric default 0.0
);