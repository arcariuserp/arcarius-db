/*
    tabla para almacenar la asignación de empleados a las tareas de los proyectos
*/


create table crm_proyecto_tarea_empleado
(
	id_crm_proyecto_tarea bigint
		constraint fk_id_crm_proyecto_tarea
			references crm_proyecto_tarea,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	id bigserial
		primary key,
	horas numeric default 0.0,
	fecha date default ('now'::text)::date
);