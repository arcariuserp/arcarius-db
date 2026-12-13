/*
    tabla para almacenar los archivos de las tareas de los proyectos
*/

create table crm_proyecto_tarea_archivo
(
	id bigserial
		constraint pk_id_crm_proyecto_tarea_archivo
			primary key,
	id_crm_proyecto_tarea bigint
		constraint fk_id_crm_proyecto_tarea
			references crm_proyecto_tarea,
	nombre varchar,
	archivo bytea,
	descripcion varchar,
	nombre_archivo varchar,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	registro timestamp default now()
);
