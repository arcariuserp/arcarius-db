/*
    catalogo de respuestas de las preguntas de los cuestionarios
    Estas son las opciones de respuesta para cada pregunta del cuestionario
*/


create table eva_cuestionario_respuesta
(
	id bigserial
		primary key,
	id_eva_cuestionario_pregunta bigint not null
		references eva_cuestionario_pregunta,
	codigo varchar,
	descripcion varchar,
	orden varchar,
	imagen bytea,
	correcta boolean default false not null,
	valor numeric default 0
);