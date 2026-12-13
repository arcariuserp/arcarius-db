/*
    tabla detalle de impuestos de ventas, relacionada con doc_impuesto y doc_venta_detalle
    aqui van los impuestos de cada detalle de la venta
*/

create table doc_venta_detalle_impuesto
(
	id_doc_impuesto bigint not null
		constraint id_doc_impuesto
			references doc_impuesto (id),
	id_doc_venta_detalle bigint not null
		constraint id_doc_venta_detalle
			references doc_venta_detalle,
	importe numeric(15,6) not null,
	importe_original numeric(15,6),
	descuento_general numeric default 0,
	id bigserial
		constraint pk_id_doc_venta_detalle_impuesto
			primary key
);