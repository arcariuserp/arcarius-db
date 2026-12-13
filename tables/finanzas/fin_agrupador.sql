/*
    catalogo de agrupadores de finanzas
*/

create table fin_agrupador
(
	id bigserial
		primary key,
	descripcion varchar,
	id_padre bigint
		constraint fk_id_padre
			references fin_agrupador,
	final boolean default true,
	orden varchar,
	ingreso boolean default false
);
