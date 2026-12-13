/*
catalogo de periodos contables fiscales
*/

create table con_periodo
(
	id bigint not null
		constraint pk_id_con_periodo
			primary key,
	id_con_periodo_estatus bigint not null
		constraint fk_id_con_periodo_estatus
			references con_periodo_estatus (id),
	ejercicio integer not null
		constraint uk_ejercicio
			unique,
	descripcion varchar not null
);