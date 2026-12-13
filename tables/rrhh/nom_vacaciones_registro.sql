/**
tabla para el registro de dias de vacaciones
+----+--------------+----+--------+--------------------------+-------+
|id  |id_rh_empleado|dias|caducado|fecha_registro            |periodo|
+----+--------------+----+--------+--------------------------+-------+
|3404|120           |6   |false   |2017-06-14 00:00:00.000000|1      |
|3864|120           |8   |false   |2018-06-14 00:00:00.000000|2      |
|3491|120           |10  |false   |2019-06-14 00:00:00.000000|3      |
|3376|120           |12  |false   |2020-06-14 00:00:00.000000|4      |
|4001|120           |14  |false   |2021-06-14 00:00:00.000000|5      |
|3324|120           |14  |false   |2022-06-14 00:00:00.000000|6      |
|3603|120           |14  |false   |2023-06-14 00:00:00.000000|7      |
|3100|120           |14  |false   |2024-06-14 00:00:00.000000|8      |
|3570|120           |14  |false   |2025-06-14 00:00:00.000000|9      |
|3813|120           |16  |false   |2026-06-14 00:00:00.000000|10     |
+----+--------------+----+--------+--------------------------+-------+

*/

create table nom_vacaciones_registro(
	id bigserial primary key,
	id_rh_empleado bigint not null references rh_empleado (id),
	dias integer,
	caducado boolean default false,
	fecha_registro timestamp default now(),
	periodo integer not null
);