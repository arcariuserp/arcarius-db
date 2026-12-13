/*
    catalogo de tipo de actividades
+--+---------------+
|id|descripcion    |
+--+---------------+
|1 |CON CLIENTES   |
|2 |CON PROVEEDORES|
|3 |CON EMPLEADOS  |
+--+---------------+

*/

create table crm_actividad_tipo
(
	id bigserial
		constraint pk_id_crm_actividad_tipo
			primary key,
	descripcion varchar
);