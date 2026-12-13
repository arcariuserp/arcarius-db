/*
	Clasificacion de la escuela
	
	1	PREESCOLAR
	2	PRIMARIA
	3	SECUNDARIA
	4	BACHILLERATO
	5	LICENCIATURA
	6	MAESTRIA
	7	DOCTORADO
	8	TECNICO SUPERIOR UNIVERSITARIO
	9	TECNICO
	10	ESPECIALIDAD

*/
create table pe_escuela_clasificacion(
	id bigint not null constraint pk_id_pe_escuela_clasificacion primary key,
	descripcion varchar
);