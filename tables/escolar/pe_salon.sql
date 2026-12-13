/*
    catalogo de salones
    1	Salon Unico	20

*/

create table pe_salon(
	id bigserial primary key,
	descripcion varchar,
	cupo integer default 0
);