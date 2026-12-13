/*
tipo de mantenimiento
+--+-----------+
|id|descripcion|
+--+-----------+
|1 |CORRECTIVO |
|2 |PREVENTIVO |
|3 |INSPECCION |
|4 |PREDICTIVO |
+--+-----------+

*/

create table mtto_tipo
(
	id bigint not null
		primary key,
	descripcion varchar
);