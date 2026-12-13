/*
    catalogo de evaluaciones y cuestionarios
    Estos solo son el encabezado de los cuestionarios, las preguntas se encuentran en la tabla eva_cuestionario_pregunta
*/

create table eva_cuestionario
(
	id bigserial
		primary key,
	id_eva_cuestionario_tipo bigint not null
		references eva_cuestionario_tipo (id),
	descripcion varchar,
	orden varchar,
	mide varchar,
	id_rh_grado bigint
		references rh_grado (id),
	tiempo time,
	codigo varchar
);