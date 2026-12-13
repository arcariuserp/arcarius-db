/*
    Clasificadores de clientes

+--+-------------------+--------------------------+-----------------------+
|id|descripcion        |fecha_registro            |id_rh_empleado_registro|
+--+-------------------+--------------------------+-----------------------+
|1 |Contratos Generales|2024-05-08 20:12:44.368412|1                      |
|2 |Aseguradora        |2024-05-08 20:12:44.368412|1                      |
+--+-------------------+--------------------------+-----------------------+

*/

create table cliente_clasifica(
	id bigserial primary key,
	descripcion varchar,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint references rh_empleado
);