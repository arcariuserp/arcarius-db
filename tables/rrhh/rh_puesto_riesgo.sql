/*
catalogo de puestos de riesgo

+--+-----------+
|id|descripcion|
+--+-----------+
|1 |Clase I    |
|2 |Clase II   |
|3 |Clase III  |
|4 |Clase IV   |
|5 |Clase V    |
|99|No Aplica  |
+--+-----------+

*/

create table rh_puesto_riesgo
(
	id bigint not null
		primary key,
	descripcion varchar
);