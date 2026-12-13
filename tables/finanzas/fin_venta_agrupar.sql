/*
Tabla para tener registro temporal de los importes de las ventas agrupadas 
por empleado para la generacion de un movimiento financiero de cobro cliente 
para poder marcar las facturas como PAGADA
*/

create table fin_venta_agrupar(
	id_doc_venta_encabezado bigint not null
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado (id),
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado (id),
	importe numeric(18,2) not null,
	id bigserial
		primary key
);