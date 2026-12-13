/*
    Listado de imagenes o archivos de los proyectos
*/

create table crm_proyecto_imagen
(
	id bigserial
		primary key,
	descripcion varchar,
	imagen bytea,
	nombre_archivo varchar,
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	registro timestamp default now(),
	tumbnail bytea
);