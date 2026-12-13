/*
catalogo de turno 
+--+-----------+--------+--------+
|id|descripcion|inicial |termina |
+--+-----------+--------+--------+
|1 |Matutino   |00:00:00|00:00:00|
|2 |Vespertino |00:00:00|00:00:00|
|3 |Nocturno   |00:00:00|00:00:00|
|4 |Mixto      |00:00:00|00:00:00|
+--+-----------+--------+--------+

*/

create table nom_turno
(
	id bigserial
		primary key,
	descripcion varchar,
	inicial time default '00:00:00'::time without time zone,
	termina time default '00:00:00'::time without time zone
);