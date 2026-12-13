/*
clasificador de las incidencias
+--+---------------------+
|id|descripcion          |
+--+---------------------+
|1 |ADMINISTRACION       |
|2 |SEGURIDAD            |
|3 |FABRICACION          |
|4 |Reclamos Cliente     |
|5 |Incidencias Proyectos|
+--+---------------------+

*/

create table crm_incidencia_clasifica
(
	id bigserial
		constraint pk_id_crm_incidencia_clasifica
			primary key,
	descripcion varchar,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	sgc boolean default false
);