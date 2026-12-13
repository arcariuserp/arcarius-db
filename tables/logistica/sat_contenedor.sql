/*
    catalogo de contenedores
+--+----------------------------------+------+----+
|id|descripcion                       |codigo|tipo|
+--+----------------------------------+------+----+
|1 |Contenedor de 6.1 Mts de longitud |TC01  |20' |
|2 |Contenedor de 12.2 Mts de longitud|TC02  |40' |
|3 |Contenedor de 13.7 Mts de longitud|TC03  |45' |
|4 |Contenedor de 14.6 Mts de longitud|TC04  |48' |
|5 |Contenedor de 16.1 Mts de longitud|TC05  |53' |
+--+----------------------------------+------+----+

*/

create table sat_contenedor
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	tipo varchar
);