/*
Catalogo de carreras
+--+------------+-----------+------+
|id|descripcion |id_pe_nivel|codigo|
+--+------------+-----------+------+
|1 |Preescolar  |1          |000   |
|2 |Secundaria  |2          |000   |
|3 |Preparatoria|3          |000   |
|4 |Especial    |4          |000   |
+--+------------+-----------+------+

*/


create table pe_carrera(
	id bigserial primary key,
	descripcion varchar,
	id_pe_nivel bigint references pe_nivel (id),
	codigo varchar
);