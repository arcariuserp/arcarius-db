/*
catalogo de clasificaciones de empleados, este es utilizado para armar el catalogo de empleados.

+--+-----------+--------------------------+-----------------------+
|id|descripcion|fecha_registro            |id_rh_empleado_registro|
+--+-----------+--------------------------+-----------------------+
|1 |Gerencia   |2024-05-08 20:12:42.011493|null                   |
|2 |Produccion |2024-05-08 20:12:42.011493|null                   |
|3 |Alternos   |2024-05-08 20:12:42.011493|null                   |
|4 |Externos   |2024-05-08 20:12:42.011493|null                   |
+--+-----------+--------------------------+-----------------------+

*/

create table rh_clasificacion
(
	id bigserial
		constraint pk_id_rh_clasificacion
			primary key,
	descripcion varchar,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id)
);