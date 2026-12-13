/*
catalogo de precios
+--+--------------+
|id|descripcion   |
+--+--------------+
|1 |Precio General|
|2 |Mayoreo       |
+--+--------------+

*/

create table inv_precio
(
	id bigint not null
		primary key
		constraint uq_inv_precio
			unique,
	descripcion varchar(50) not null
);