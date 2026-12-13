/*
    catalogo de centros de costos
*/

create table cc_catalogo
(
	id bigint not null
		primary key,
	descripcion varchar not null
		unique,
	ubicacion varchar,
	id_padre bigint
		constraint fk_id_cc_catalogo
			references cc_catalogo,
	final boolean default true,
	predeterminado boolean default false,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo,
	id_fin_estado_flujo bigint
		constraint fk_id_fin_estado_flujo
			references fin_estado_flujo (id),
	agrupador varchar
);