/*
    tabla para almacenar las claves de productos o servicios del SAT
*/

create table sat_claveprodserv
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar,
	activo boolean default false
);
