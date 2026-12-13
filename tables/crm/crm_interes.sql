/*
catalogo de tipo de interes en las oportuinidades
+--+-----------+
|id|descripcion|
+--+-----------+
|1 |Alto       |
|2 |Medio      |
|3 |Bajo       |
+--+-----------+

*/

create table crm_interes
(
	id bigserial
		primary key,
	descripcion varchar
);