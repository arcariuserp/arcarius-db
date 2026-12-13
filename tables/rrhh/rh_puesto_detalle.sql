/*
Asignacion de las descripciones a los puestos de trabajo.
Así como las candiciones con respecto a cada descripcion

+--+-----------+-----------+
|id|titulo     |descripcion|
+--+-----------+-----------+
|19|CONDICIONES|HORARIO    |
+--+-----------+-----------+

+--+-----------------+
|id|descripcion      |
+--+-----------------+
|14|Coordinador de IT|
+--+-----------------+

+--+------------------------+-----------------------------+------------+
|id|id_rh_puesto_descripcion|descripcion                  |id_rh_puesto|
+--+------------------------+-----------------------------+------------+
|1 |3                       |Titulo de Diseñador          |21          |
|2 |6                       |1 Año                        |21          |
|3 |15                      |Minimo                       |21          |
|4 |19                      |Lunes a viernes de 8 AM a 6PM|14          |
+--+------------------------+-----------------------------+------------+

*/

create table rh_puesto_detalle(
	id bigserial		primary key,
	id_rh_puesto_descripcion bigint not null
		constraint fk_id_rh_puesto_descripcion
			references rh_puesto_descripcion (id),
	descripcion varchar,
	id_rh_puesto bigint
		constraint fk_id_rh_puesto
			references rh_puesto match full
);