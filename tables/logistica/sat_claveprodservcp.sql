/*
    catalogo de productos SAT para efectos de carta porte
*/

create table sat_claveprodservcp
(
	id bigserial
		primary key,
	descripcion varchar,
	similares varchar,
	codigo varchar,
	peligroso varchar,
	activo boolean default false
);