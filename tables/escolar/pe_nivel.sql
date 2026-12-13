/*

catalogo de niveles escolares

+--+------------+------+-------+
|id|descripcion |codigo|literal|
+--+------------+------+-------+
|1 |PREESCOLAR  |1001  |       |
|2 |PRIMARIA    |1002  |       |
|3 |SECUNDARIA  |1003  |       |
|4 |BACHILLERATO|1004  |       |
|5 |LICENCIATURA|1005  |       |
|6 |MAESTRIA    |1006  |       |
|7 |DOCTORADO   |1007  |       |
|8 |ESPECIAL    |1008  |       |
+--+------------+------+-------+

*/

create table pe_nivel(
	id bigserial primary key,
	descripcion varchar,
	codigo varchar,
	literal char
);