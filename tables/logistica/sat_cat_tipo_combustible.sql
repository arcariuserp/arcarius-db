/*
    catalogo de tipo combustible

    valores:
    1	Gasolina menor a 92 octanos
    2	Gasolina mayor o igual a 92 octanos
    3	Diesel
    4	Diesel Marino
    5	Otros

*/


create table sat_cat_tipo_combustible
(
	id bigint not null
		primary key,
	descripcion varchar
);