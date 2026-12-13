/*
catalogo de tablas de impuestos
+--+----------+------------------+----------------+----------+------------------+
|id|fecha     |descripcion       |id_rh_tabla_tipo|id_periodo|id_nom_nomina_tipo|
+--+----------+------------------+----------------+----------+------------------+
|29|2026-01-01|TABLA MENSUAL 2026|3               |null      |4                 |
|30|2026-01-01|TABLA ANUAL 2026  |5               |null      |3                 |
+--+----------+------------------+----------------+----------+------------------+

*/

create table rh_tabla
(
	id bigint not null
		constraint pk_id_rh_tabla
			primary key,
	fecha date not null,
	descripcion varchar,
	id_rh_tabla_tipo bigint not null
		constraint fk_id_rh_tabla_tipo
			references rh_tabla_tipo (id),
	id_periodo bigint
		constraint fk_id_periodo
			references periodo,
	id_nom_nomina_tipo bigint
		constraint fk_id_nom_nomina_tipo
			references nom_nomina_tipo (id) match full
);