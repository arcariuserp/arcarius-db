/*
    catalgo de tipo de trafico
+--+-------------------------------+------+
|id|descripcion                    |codigo|
+--+-------------------------------+------+
|1 |Tráfico local                  |TT01  |
|2 |Tráfico interlineal remitido   |TT02  |
|3 |Tráfico interlineal recibido   |TT03  |
|4 |Tráfico interlineal en tránsito|TT04  |
+--+-------------------------------+------+

*/

create table sat_tipodetrafico
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);