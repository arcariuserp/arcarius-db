/*
Tabla de estatus
+--+-----------+
|id|descripcion|
+--+-----------+
|1 |ABIERTO    |
|2 |CERRADO    |
+--+-----------+

*/

create table con_periodo_estatus
(
	id bigint not null
		constraint pk_id_con_periodo_estatus
			primary key,
	descripcion varchar not null
);