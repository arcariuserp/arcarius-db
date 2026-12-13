/*
    catalogo de unidades de medida para aduana y utilizadas para CFDI de exportacion
*/

create table sat_unidadaduana
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);