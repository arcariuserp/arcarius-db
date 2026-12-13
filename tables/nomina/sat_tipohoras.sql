/*
catalogo de tipos de horas
+--+-----------+------+
|id|descripcion|codigo|
+--+-----------+------+
|1 |Dobles     |01    |
|2 |Triples    |02    |
|3 |Simples    |03    |
+--+-----------+------+

*/

create table sat_tipohoras
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar
);