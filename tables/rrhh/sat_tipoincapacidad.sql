/*
catalogo de tipos de incapacidad del SAT
+--+----------------------------------------------------------------+------+
|id|descripcion                                                     |codigo|
+--+----------------------------------------------------------------+------+
|1 |Riesgo de trabajo.                                              |01    |
|2 |Enfermedad en general.                                          |02    |
|3 |Maternidad.                                                     |03    |
|4 |Licencia por cuidados médicos de hijos diagnosticados con cáncer|04    |
+--+----------------------------------------------------------------+------+

*/

create table sat_tipoincapacidad
(
	id bigint not null
		primary key,
	descripcion varchar,
	codigo varchar
);