/*
    catalogo fiscal de regimenes fiscales
+--+---------------------------------------------------+------+-------+------+-----+
|id|descripcion                                        |codigo|id_pais|fisica|moral|
+--+---------------------------------------------------+------+-------+------+-----+
|1 |General de Ley Personas Morales                    |601   |146    |false |true |
|2 |Personas Morales con Fines no Lucrativos           |603   |146    |false |true |
|3 |Sueldos y Salarios e Ingresos Asimilados a Salarios|605   |146    |true  |false|
+--+---------------------------------------------------+------+-------+------+-----+

*/


create table sat_regimenfiscal(
	id bigint not null primary key,
	descripcion varchar,
	codigo varchar,
	id_pais bigint references pais (id),
	fisica boolean default false,
	moral boolean default false
);