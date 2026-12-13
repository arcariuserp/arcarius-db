/*
    catalogo de tipos de puerto y estacion
+--+----------------------+------+-----------+
|id|descripcion           |codigo|transporte |
+--+----------------------+------+-----------+
|1 |Origen Nacional       |01    |02, 03 y 04|
|2 |Intermedia            |02    |02, 03 y 04|
|3 |Destino Final Nacional|03    |02, 03 y 04|
+--+----------------------+------+-----------+


*/

create table sat_tipo_puertoestacion
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	transporte varchar
);