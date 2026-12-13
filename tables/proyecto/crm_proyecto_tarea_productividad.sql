/*
    Tabla para almacenar la productividad de los empleados en las tareas de los proyectos
*/


create table crm_proyecto_tarea_productividad
(
	id bigserial
		primary key,
	id_crm_indice_productividad bigint
		constraint fk_id_crm_indice_productividad
			references crm_indice_productividad (id),
	id_crm_proyecto_tarea_empleado bigint
		constraint fk_id_crm_proyecto_tarea_empleado
			references crm_proyecto_tarea_empleado,
	cantidad numeric default 0.0
);