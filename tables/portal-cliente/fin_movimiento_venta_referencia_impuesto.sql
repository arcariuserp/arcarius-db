/*
tabla para tener registro de los importes de los impuestos que se marcaron como PAGADAS en un movimiento 
financiero de cobro a clientes
*/

create table fin_movimiento_venta_referencia_impuesto
(
	id bigserial
		primary key,
	id_fin_movimiento_venta_referencia bigint not null
		constraint fk_id_fin_movimiento_venta_referencia
			references fin_movimiento_venta_referencia (id),
	id_doc_impuesto bigint not null
		constraint fk_doc_impuesto
			references doc_impuesto (id),
	importe numeric
);