/*
    catalogo de claves de transporte
+--+----------------------+------+
|id|descripcion           |codigo|
+--+----------------------+------+
|1 |Autotransporte        |01    |
|2 |Transporte Marítimo   |02    |
|3 |Transporte Aéreo      |03    |
|4 |Transporte Ferroviario|04    |
+--+----------------------+------+

*/

create table sat_cvetransporte
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);