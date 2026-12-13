/*
catalogo de prioridades para actividades, incidencias y muy importante para calendario
+--+-----------+-------+
|id|descripcion|color  |
+--+-----------+-------+
|1 |ALTA       |#e91e63|
|3 |BAJA       |#07830c|
|2 |MEDIA      |#ff5722|
|4 |Importante |#e3165b|
+--+-----------+-------+

*/

create table crm_prioridad
(
	id bigserial
		constraint pk_id_crm_prioridad
			primary key,
	descripcion varchar,
	color varchar default '#ccc'::character varying
);
