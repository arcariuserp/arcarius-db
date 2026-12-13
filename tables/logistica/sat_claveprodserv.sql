/*
    catalogo de productos SAT para todos los productos que se facturan dentro del XML
*/

create table sat_claveprodserv
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar,
	activo boolean default false
);