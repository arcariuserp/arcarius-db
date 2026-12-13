create table pe_ciclo_escolar(
	id bigserial constraint pk_id_pe_ciclo_escolar primary key,
	descripcion varchar constraint uq_descripcion_pe_ciclo_escolar unique,
	fecha_inicial date,
	fecha_final date
);