/*
tabla de clasificacion de alternos

Ejemplo:
+--+------+----------------+
|id|codigo|descripcion     |
+--+------+----------------+
|1 |001   |GOBIERNO IMSS   |
|2 |002   |GOBIERNO General|
|3 |003   |PRIVADO         |
+--+------+----------------+

*/

create table inv_alterno_clasifica
(
	id bigserial
		primary key,
	codigo varchar,
	descripcion varchar
);