/*
tabla para tener registro de los importes de las ventas que se marcaron como PAGADAS en un movimiento financiero de cobro cliente
Estos importes pueden ser por el total de la factura o por un importe parcial de la misma.
*/


create table fin_movimiento_venta_referencia
(
	id_fin_movimiento_encabezado bigint not null
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado (id),
	id_doc_venta_encabezado bigint not null
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado (id),
	importe numeric(18,2) not null,
	id bigserial
		constraint pk_id_fin_movimiento_venta_referencia
			primary key
);