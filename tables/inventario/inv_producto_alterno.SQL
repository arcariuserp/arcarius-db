/*
Tabla de relacion entre los productos y sus alternos

+----+---------------+--------------+
|id  |id_inv_producto|id_inv_alterno|
+----+---------------+--------------+
|1570|10141          |8890          |
|1571|10142          |8888          |
|1574|10143          |1437          |
|1575|10144          |1155          |
+----+---------------+--------------+

*/

create table inv_producto_alterno(
	id bigserial
		primary key,
	id_inv_producto bigint not null
		references inv_producto,
	id_inv_alterno bigint not null
		references inv_alterno,
	constraint uq_producto_alterno
		unique (id_inv_producto, id_inv_alterno)
);