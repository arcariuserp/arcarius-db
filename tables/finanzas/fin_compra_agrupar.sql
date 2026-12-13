/*
Tabla para tener registro temporal de los importes de las compras agrupadas 
por empleado para la generacion de un movimiento financiero de pago proveedor 
para poder marcar las ordenes o entradas de compra como PAGADA
*/

create table fin_compra_agrupar
(
	id_doc_compra_encabezado bigint not null
		constraint fk_id_doc_compra_encabezado
			references doc_compra_encabezado (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	importe numeric(18,2) not null,
	id bigserial
		primary key
);