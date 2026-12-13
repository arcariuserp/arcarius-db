/*
    catalogo de puertos y estaciones

+--+------------+------+----------+------------+
|id|descripcion |codigo|transporte|nacionalidad|
+--+------------+------+----------+------------+
|1 |Rosarito    |PM001 |02        |México      |
|2 |La Misión   |PM002 |02        |México      |
|3 |El Sauzal   |PM003 |02        |México      |
|4 |Marina Coral|PM004 |02        |México      |
|5 |Ensenada    |PM005 |02        |México      |
+--+------------+------+----------+------------+

*/

create table sat_puertoestacion
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	transporte varchar,
	nacionalidad varchar,
	iata varchar,
	linea_ferrea varchar
);