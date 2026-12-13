/*
catalogo de tipos de nomina
+--+---------------------+------+
|id|descripcion          |codigo|
+--+---------------------+------+
|1 |Nómina ordinaria     |O     |
|2 |Nómina extraordinaria|E     |
+--+---------------------+------+

*/

create table sat_nomina_tipo
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar
);
