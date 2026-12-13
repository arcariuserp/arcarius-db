/*
catalogo de tipos de historial de los empleados, por ejemplo: alta, baja, reingreso.

+--+-----------+
|id|descripcion|
+--+-----------+
|1 |ALTA       |
|2 |BAJA       |
|3 |REINGRESO  |
+--+-----------+

*/

create table rh_historial_tipo(
	id bigserial
		constraint pk_id_rh_historial_tipo
			primary key,
	descripcion varchar
);