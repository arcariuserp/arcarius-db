/*
	Tabla de clasificaciones de equipos
	id_rpt_encabezado - relacion con reporte para poder imprimir personalizado por clasificacion
*/

create table tal_equipo_clasifica(
	id bigserial primary key,
	descripcion varchar,
	estilo text,
	mensaje varchar,
	id_rpt_encabezado bigint not null constraint fk_id_rpt_encabezado references rpt_encabezado match full,
	funcion text default ''::text,
	folio bigint not null,
	activo boolean default true
);