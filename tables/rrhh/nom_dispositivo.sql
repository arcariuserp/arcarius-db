/*
catalogo de dispositivos para el control de asistencia.

+--+------------------------+--------------+------+
|id|descripcion             |ip            |puerto|
+--+------------------------+--------------+------+
|1 |Biometrico Ver 1.0      |192.168.1.202 |5006  |
|4 |Gate A                  |192.168.1.35  |0     |
|5 |Gate Guanajuato         |189.128.72.142|5006  |
|10|Principal Gate Queretaro|189.128.72.142|500501|
+--+------------------------+--------------+------+

*/

create table nom_dispositivo(
	id bigserial
		primary key,
	descripcion varchar
		constraint descripcion_unica
			unique,
	ip varchar,
	puerto integer default 0,
	constraint ip_unica
		unique (ip, puerto)
);