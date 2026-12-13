/*
catalogo de ubicaciones para los registros de asistencia
+--+-----------+
|id|descripcion|
+--+-----------+
|1 |PRINCIPAL  |
+--+-----------+

*/

create table nom_registro_ubicacion
(
	id bigserial
		primary key,
	descripcion varchar
);