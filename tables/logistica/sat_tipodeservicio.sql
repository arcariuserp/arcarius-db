/*
    catalogo de tipos de servicio del SAT

    valores:
+--+------------------------------------+------+----------+
|id|descripcion                         |codigo|contenedor|
+--+------------------------------------+------+----------+
|1 |Carros Ferroviarios                 |TS01  |0         |
|2 |Carros Ferroviarios intermodal      |TS02  |1         |
|3 |Tren unitario de carros ferroviarios|TS03  |0         |
|4 |Tren unitario Intermodal            |TS04  |1         |
+--+------------------------------------+------+----------+

*/

create table sat_tipodeservicio(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	contenedor varchar
);