/*
    tabala para registro de los posibles impuestos que se aplican a cada detalle de gasto
*/

create table con_gasto_detalle_impuesto
(
	id_doc_impuesto bigint not null
		constraint id_doc_impuesto
			references doc_impuesto (id),
	id_con_gasto_detalle bigint not null
		constraint fk_id_con_gasto_detalle
			references con_gasto_detalle,
	importe numeric(15,2) not null,
	cargo boolean default true not null,
	base numeric default 0,
	id bigserial
		constraint pk_id_con_gasto_detalle_impuesto
			primary key
);