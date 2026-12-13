/*
catalogo de tipos de averias
+--+--------------------------+
|id|descripcion               |
+--+--------------------------+
|2 |IMPACTO PARCIAL           |
|3 |IMPACTO TOTAL             |
|4 |ROTO                      |
|5 |DOBLADO                   |
|7 |CORTO CIRCUITO            |
|8 |ERROR DE SOFTWARE         |
|9 |ERROR DE HARDWARE         |
|30|Cambio de aceite y filtros|
|31|Pintura Exterior          |
+--+--------------------------+

*/


create table mtto_averias
(
	id bigserial
		primary key,
	descripcion varchar
);