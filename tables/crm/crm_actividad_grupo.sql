/*
catalogo de grupos de actividades, para poder organizar actividades o tener otro identificador
*/

create table crm_actividad_grupo
(
	id bigserial
		primary key,
	id_rh_empleado bigint not null
		references rh_empleado,
	privado boolean default true,
	descripcion varchar,
	color varchar
);
