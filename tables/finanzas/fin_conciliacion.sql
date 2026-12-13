/*
Tabla de registro de las conciliaciones bancarias, para poder tener un control de los movimientos que se 
han conciliado y los que no.
Aqui solo tendremos los datos del encabezado de la conciliacion como banco, periodo, ejercicio, estatus, etc.
*/

create table fin_conciliacion
(
	id bigserial
		constraint pk_id_fin_conciliacion
			primary key,
	id_fin_banco bigint not null,
	ejercicio integer not null,
	periodo integer not null,
	id_doc_estatus bigint not null
		constraint fk_id_doc_estatus
			references doc_estatus (id),
	saldo_inicial numeric default 0 not null,
	tc numeric default 0.00,
	id_doc_tipo bigint
		constraint fk_id_doc_tipo
			references doc_tipo,
	folio bigint,
	unique (id_fin_banco, ejercicio, periodo),
	constraint fin_conciliacion_id_fin_banco_ejercicio_periodo_key1
		unique (id_fin_banco, ejercicio, periodo)
);