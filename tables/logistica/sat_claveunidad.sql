/*
    catalogo de unidades de medida del SAT
*/

create table sat_claveunidad
(
	id bigint default nextval('sat_claveunidad_id_seq'::regclass) not null
		primary key,
	descripcion varchar,
	observaciones varchar,
	codigo varchar,
	simbolo varchar,
	inicial date,
	final date
);