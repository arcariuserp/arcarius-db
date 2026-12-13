/*
    catalogo de materiales peligrosos

+--+-------------------------------------------------------------------------------------+------+-----+----------+-------------------------------------------------------------------------------------------------------------+
|id|descripcion                                                                          |codigo|clase|secundario|nombre_tecnico                                                                                               |
+--+-------------------------------------------------------------------------------------+------+-----+----------+-------------------------------------------------------------------------------------------------------------+
|1 |PICRATO DE AMONIO seco o humedecido con menos de 10%, en masa, de agua               |0004  |1.1D |          |                                                                                                             |
|2 |CARTUCHOS PARA ARMAS, con carga explosiva                                            |0005  |1.1F |          |                                                                                                             |
|3 |CARTUCHOS PARA ARMAS, con carga explosiva                                            |0006  |1.1E |          |                                                                                                             |
|4 |CARTUCHOS PARA ARMAS, con carga explosiva                                            |0007  |1.2F |          |                                                                                                             |
|5 |MUNICIONES INCENDIARIAS con o sin carga detonante, carga expulsora o carga propulsora|0009  |1.2G |          |                                                                                                             |
|6 |MUNICIONES INCENDIARIAS con o sin carga detonante carga expulsora o carga propulsora |0010  |1.3G |          |                                                                                                             |
|7 |CARTUCHOS PARA ARMAS, CON PROYECTIL INERTE, o CARTUCHOS PARA ARMAS DE PEQUEÑO CALIBRE|0012  |1.4S |          |                                                                                                             |
|8 |CARTUCHOS PARA ARMAS, SIN BALA, o CARTUCHOS PARA ARMAS DE PEQUEÑO CALIBRE, SIN BALA  |0014  |1.4S |          |                                                                                                             |
|9 |MUNICIONES FUMIGENAS con o sin carga detonante carga expulsora o carga propulsora    |0015  |1.2G |          |                                                                                                             |
|10|MUNICIONES FUMIGENAS con o sin carga detonante, carga expulsora o carga propulsora   |0016  |1.3G |          |                                                                                                             |
|11|MUNICIONES LACRIMOGENAS con carga detonante, carga expulsora o carga propulsora      |0018  |1.2G |6.1 8     |                                                                                                             |
|12|MUNICIONES LACRIMOGENAS con carga detonante, carga expulsora o carga propulsora      |0019  |1.3G |6.1 8     |                                                                                                             |
|13|MUNICIONES TOXICAS con carga detonante, carga expulsora o carga propulsora           |0020  |1.2K |6.1       |Substancias y objetos que presentan un riesgo de proyección, pero no de explosión de la totalidad de la masa.|
+--+-------------------------------------------------------------------------------------+------+-----+----------+-------------------------------------------------------------------------------------------------------------+

otros....

*/

create table sat_materialpeligroso
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar,
	clase varchar,
	secundario varchar,
	nombre_tecnico varchar
);