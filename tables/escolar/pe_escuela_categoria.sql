/*
	ctaegoria de la escuela para identificacion de privada o publica
	1	PUBLICA
	2	PRIVADA
*/


create table pe_escuela_categoria(
	id bigint not null constraint pk_id_pe_escuela_categoria primary key,
	descripcion varchar
);
