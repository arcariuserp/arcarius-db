/*
catalogo de monedas

+---+--------------------+-------+--------+---------+------+
|id |descripcion         |simbolo|simbolo2|operacion|activa|
+---+--------------------+-------+--------+---------+------+
|48 |Euro                |EUR    |EUR     |2        |true  |
|147|Dólar estadounidense|USD    |USD     |2        |true  |
|101|Pesos               |MXN    |MXN     |-1       |true  |
|12|Dólar de Barbados|BBD    |BBD     |-1       |false |
|13|Taka de Bangladés|BDT    |BDT     |-1       |false |
+--+-----------------+-------+--------+---------+------+


*/

create table fin_moneda
(
	id bigint not null
		constraint pk_id_moneda
			primary key,
	descripcion varchar(255) not null,
	simbolo varchar(10),
	simbolo2 varchar,
	operacion integer default '-1'::integer not null,
	activa boolean default false
);