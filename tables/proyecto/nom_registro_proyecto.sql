/*
    Tabla para relacionar empleados con los proyectos y el registro de horas reales del proyecto, para lo cual utilizamos las columnas de id_nom_registro, id_crm_proyecto, horas, dobles y triples.
	Ademas se registran horas se cargan dentro de formularios en tablero de actividades(listado, kanban o cronograma) para la planeación de las horas del proyecto
	para lo cual usaremos las columnas id_crm_proyecto_tarea, id_rh_empleado y horas
*/

create table nom_registro_proyecto
(
	id bigserial
		primary key,
	id_nom_registro bigint
		constraint fk_id_nom_registro
			references nom_registro (id) match full,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto match full,
	horas numeric,
	dobles numeric,
	triples numeric,
	tiempo time,
	tiempo_doble time,
	tiempo_triple time,
	id_crm_proyecto_tarea bigint
		references crm_proyecto_tarea,
	id_rh_empleado bigint
		references rh_empleado,
	dias numeric
);