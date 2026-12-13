/*
    catalogo de tipo de materiales
+--+------+---------------------------------------+----------+-----+
|id|codigo|descripcion                            |inicial   |final|
+--+------+---------------------------------------+----------+-----+
|1 |01    |Materia prima                          |2024-07-17|null |
|2 |02    |Materia procesada                      |2024-07-17|null |
|3 |03    |Materia terminada (producto terminado) |2024-07-17|null |
|4 |04    |Materia para la industria manufacturera|2024-07-17|null |
|5 |05    |Otra                                   |2024-07-17|null |
+--+------+---------------------------------------+----------+-----+

*/

create table sat_tipo_materia
(
	id bigserial
		primary key,
	codigo varchar,
	descripcion varchar,
	inicial date,
	final date
);