/*
    catalofo de claves de tipo de carga

+--+---------------------------+------+
|id|descripcion                |codigo|
+--+---------------------------+------+
|1 |Carga General Suelta       |CGS   |
|2 |Carga General Contenerizada|CGC   |
|3 |Gran Mineral               |GMN   |
|4 |Granel Agrícola            |GAG   |
|5 |Otros Fluidos              |OFL   |
|6 |Petróleo y Derivados       |PYD   |
+--+---------------------------+------+

*/

create table sat_clavetipocarga(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);