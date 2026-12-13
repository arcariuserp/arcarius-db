/*
tabla para registro de impuestos de partidas de compras
*/


create table doc_compra_detalle_impuesto
(
	id_doc_impuesto bigint not null
		constraint id_doc_impuesto
			references doc_impuesto (id),
	id_doc_compra_detalle bigint not null
		constraint id_doc_compra_detalle
			references doc_compra_detalle,
	importe numeric(15,2) not null,
	id bigserial
		primary key,
	descuento_general numeric default 0
);

alter table doc_compra_detalle_impuesto owner to postgres;

create index idx_id_doc_compra_detalle
	on doc_compra_detalle_impuesto (id_doc_compra_detalle);