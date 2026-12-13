
/*
catalogo de turnos
+--+-----------+--------+--------+
|id|descripcion|inicial |termina |
+--+-----------+--------+--------+
|1 |Matutino   |07:00:00|16:00:00|
|2 |Vespertino |16:00:00|00:00:00|
|3 |Nocturno   |00:00:00|07:00:00|
|4 |Mixto      |07:00:00|20:00:00|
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