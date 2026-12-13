/*
tabla para clasificar las oportunidades y poder tener grupos de oportunidades
+--+--------------------+
|id|descripcion         |
+--+--------------------+
|1 |Nuevas Oportunidades|
|2 |Clientes Existentes |
+--+--------------------+

*/

create table crm_fase_clasificacion
(
	id bigserial
		primary key,
	descripcion varchar,
	orden integer default 1
);