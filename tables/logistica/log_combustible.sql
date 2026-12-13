/*
    catalogo de tipos de combustible

    valores:
    1	Gasolina Magna	0	5
    2	Gasolina Premium	0	5
    3	Gasolina Magna Oxigenada	0	5
    4	Gasolina Diesel	0	5
    5	Hidrógeno	0	5
    6	Turbina	0	5

*/

create table log_combustible(
	id bigint not null primary key,
	descripcion varchar,
	costo numeric,
	id_sat_cat_tipo_combustible bigint not null
		constraint fk_id_sat_cat_tipo_combustible
			references sat_cat_tipo_combustible (id)
);