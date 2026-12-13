/*
catalogo de respuestas previamente creadas
+--+------------+-----+-----+-----+
|id|descripcion |valor|fecha|orden|
+--+------------+-----+-----+-----+
|1 |SI          |5    |null |2    |
|2 |NO          |0    |null |1    |
|3 |Pruebasss   |0    |null |0    |
|4 |2           |2    |null |2    |
|5 |3           |3    |null |3    |
|6 |4           |4    |null |4    |
|7 |5           |5    |null |5    |
|8 |Pago Contado|1    |null |1    |
|9 |Pago 8 Dias |2    |null |2    |
+--+------------+-----+-----+-----+

*/

create table frm_opciones
(
	id bigserial
		primary key,
	descripcion varchar,
	valor numeric,
	fecha date,
	orden numeric
);