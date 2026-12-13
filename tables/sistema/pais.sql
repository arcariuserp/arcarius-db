create table pais(
	id bigserial constraint pk_id_pais primary key,
	descripcion varchar,
	c_pais varchar,
	predeterminado boolean default false,
	idioma varchar(2),
	iso_2 varchar(2),
	iso_3 varchar(3),
	iso_num integer,
	codigo_tel varchar(4)
);