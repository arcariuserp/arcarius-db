/*
	tabla para personalizar los datos que estaremos obteniendo por cada uno de los equipos.
	Esta parte de dinamica en relacion a los datos de los equipo, ya que el usuario podria necesitar valores no estandarizados y requiere personalizar su formulario.
*/

create table tal_equipo_detalle(
	id bigserial primary key,
	id_tal_equipo_clasifica bigint not null constraint fk_id_tal_equipo_clasifica references tal_equipo_clasifica (id),
	id_tal_equipo_campo_tipo bigint not null constraint fk_id_tal_equipo_campo_tipo references tal_equipo_campo_tipo (id),
	descripcion varchar,
	orden numeric,
	tabla varchar,
	columna varchar,
	condicion varchar,
	obligatorio boolean default false
);
