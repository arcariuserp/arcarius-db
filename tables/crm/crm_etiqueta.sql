/*
    catalogo de etiquetas para identificar actividades o incidencias, estas etiquetas pueden ser privadas o publicas.
*/

create table crm_etiqueta
(
	id bigserial
		primary key,
	id_rh_empleado bigint not null
		references rh_empleado,
	privado boolean default true,
	descripcion varchar,
	color varchar
);