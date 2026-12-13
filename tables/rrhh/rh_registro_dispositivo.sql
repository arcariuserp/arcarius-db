/*
catalogo de dispositivos de registro de asistencia
+--+---------------+
|id|descripcion    |
+--+---------------+
|1 |Queretaro      |
|2 |San Luis Potosi|
|3 |Guanajuato     |
|4 |Hidalgo        |
+--+---------------+

*/

create table rh_registro_dispositivo(
	id bigserial
		primary key,
	descripcion varchar
);
