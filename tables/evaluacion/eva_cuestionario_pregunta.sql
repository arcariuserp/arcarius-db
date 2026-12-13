/*
    catalogo de preguntas de los cuestionarios
*/


create table eva_cuestionario_pregunta
(
	id bigserial
		primary key,
	id_eva_cuestionario bigint not null
		references eva_cuestionario,
	codigo varchar,
	descripcion varchar,
	orden varchar,
	imagen bytea,
	id_eva_cuestionario_pregunta bigint
		references eva_cuestionario_pregunta
		constraint eva_cuestionario_pregunta_id_eva_cuestionario_pregunta_fkey1
			references eva_cuestionario_pregunta,
	id_rpt_parametro_tipo bigint
		references rpt_parametro_tipo
		constraint eva_cuestionario_pregunta_id_rpt_parametro_tipo_fkey1
			references rpt_parametro_tipo,
	consulta varchar,
	observaciones varchar default ''::character varying,
	obligatorio boolean default false,
	titulo boolean default false,
	subtitulo boolean default false
);