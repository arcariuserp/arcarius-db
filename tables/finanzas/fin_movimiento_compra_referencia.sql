/*
tabla para tener registro de los importes de las compras que se marcaron como PAGADAS en un movimiento financiero de pago proveedor
Estos importes pueden ser por el total de la compra o por un importe parcial de la misma.
*/

create table fin_movimiento_compra_referencia
(
	id_fin_movimiento_encabezado bigint not null
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado (id),
	id_doc_compra_encabezado bigint not null
		constraint fk_id_doc_compra_encabezado
			references doc_compra_encabezado (id),
	importe numeric(18,2) not null,
	id_con_gastoingreso_detalle bigint
		constraint fk_id_con_gastoingreso_detalle
			references con_gastoingreso_detalle (id),
	id bigserial
		constraint pk_fin_movimiento_compra_referencia
			primary key
);