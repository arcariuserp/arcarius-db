/*
	tabla para almacenar archivos relacionados con el equipo, así como un tumbnail para tener una imagen pequeña
*/


create table tal_equipo_archivo(
	id bigserial primary key,
	id_tal_equipo bigint not null constraint fk_id_tal_equipo references tal_equipo,
	nombre varchar,
	imagen bytea,
	tumbnail bytea
);