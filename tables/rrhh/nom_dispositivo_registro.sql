/*
Tabla para registrar los registros de los dispositivos de los empleados, 
para poder llevar un control de asistencia.

Aqui se descargan en su totalidad los registros de los dispositivos, 
y posteriormente se procesan para determinar si son entradas o salidas.

+--+--------------+------------------+--------------------------+---------+
|id|id_rh_empleado|id_nom_dispositivo|registro                  |procesado|
+--+--------------+------------------+--------------------------+---------+
|1 |2             |1                 |2026-06-25 08:22:09.000000|true     |
|2 |2             |1                 |2026-06-25 14:22:11.000000|true     |
|3 |2             |1                 |2026-06-25 14:22:09.000000|true     |
|4 |2             |1                 |2026-06-25 08:22:11.000000|true     |
+--+--------------+------------------+--------------------------+---------+

*/

create table nom_dispositivo_registro(
	id bigserial
		primary key,
	id_rh_empleado bigint,
	id_nom_dispositivo bigint not null
		constraint fk_id_nom_dispositivo
			references nom_dispositivo match full,
	registro timestamp,
	procesado boolean default false
);