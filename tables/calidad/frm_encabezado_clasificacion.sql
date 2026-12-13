/*
clasificaciones de formualrios

+--+------------+
|id|descripcion |
+--+------------+
|1 |Almacen     |
|2 |Calidad     |
|3 |Compras     |
|4 |Cotizaciones|
+--+------------+

*/

create table frm_encabezado_clasificacion
(
	id bigserial
		primary key,
	descripcion varchar
);