/*
 tabla para registrar el salario de los empleados, se puede tener un historial de salarios por empleado.

+--------------+-------------+-------+-----------+---+--------+------------+------+------------------+-----------+-------------------+--------------------------+
|id_rh_empleado|fecha_inicial|salario|fecha_final|id |sdi_fijo|sdi_variable|sdi   |id_rh_salario_tipo|log_salario|id_nom_imss_salario|registro                  |
+--------------+-------------+-------+-----------+---+--------+------------+------+------------------+-----------+-------------------+--------------------------+
|1             |2024-01-01   |500    |2024-02-29 |781|522.6   |0           |522.6 |1                 |0          |null               |2024-01-09 10:43:01.036423|
|1             |2024-03-01   |550    |2024-08-31 |782|574.86  |0           |574.86|2                 |0          |null               |2024-03-21 09:18:40.715689|
|1             |2024-09-01   |600    |2024-08-31 |786|627.9   |50          |677.9 |1                 |0          |null               |2024-09-07 13:07:50.036418|
|1             |2025-07-04   |800    |2025-12-31 |827|850     |10          |860   |1                 |0          |null               |2025-11-13 12:43:37.913895|
|1             |2026-01-01   |850    |null       |828|888.42  |0           |888.42|1                 |0          |null               |2026-03-23 07:03:06.348450|
+--------------+-------------+-------+-----------+---+--------+------------+------+------------------+-----------+-------------------+--------------------------+

*/

create table rh_salario(
	id_rh_empleado bigint not null
		constraint fk_rh_empleado
			references rh_empleado,
	fecha_inicial date not null,
	salario numeric not null,
	fecha_final date,
	id bigserial
		constraint pk_id_rh_salario
			primary key,
	sdi_fijo numeric default 0.00,
	sdi_variable numeric default 0.00,
	sdi numeric default 0.00,
	id_rh_salario_tipo bigint
		constraint fk_id_rh_salario_tipo
			references rh_salario_tipo,
	log_salario numeric default 0.00,
	id_nom_imss_salario bigint
		constraint fk_id_nom_imss_salario
			references nom_imss_salario,
	registro timestamp default now(),
	constraint uq_rh_salario_fecha
		unique (id_rh_empleado, fecha_inicial)
);