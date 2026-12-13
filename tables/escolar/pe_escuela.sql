create table pe_escuela(
	id bigserial not null primary key,
	nombre varchar,
	matricula varchar,
	calle varchar,
	num_ext varchar,
	num_int varchar,
	colonia varchar,
	cp varchar,
	telefono varchar,
	id_pe_escuela_tipo bigint not null constraint fk_id_pe_escuela_tipo references pe_escuela_tipo (id),
	id_pe_escuela_clasificacion bigint constraint fk_id_pe_escuela_clasificacion references pe_escuela_clasificacion (id),
	id_pe_escuela_categoria bigint not null constraint fk_id_pe_escuela_categoria references pe_escuela_categoria (id) on update restrict on delete restrict,
	id_municipio bigint not null constraint fk_municipio references municipio (id),
	fecha date,
	id_doc_estatus bigint not null references doc_estatus(id),
	acuerdo varchar,
	fecha_acuerdo date
);