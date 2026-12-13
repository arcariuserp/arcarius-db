
/*
	Tipo de escuela
	
	1	MATUTINA
	2	VESPERTINA
	3	MIXTA

*/

create table pe_escuela_tipo(
	id bigint not null constraint pk_id_pe_escuela_tipo primary key,
	descripcion varchar
);