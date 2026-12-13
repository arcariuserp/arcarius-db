/*
tabla para tener registro de los importes de los gastos que se marcaron como PAGADAS en un movimiento financiero de pago a proveedores
o pago a empleados como reelmentos, anticipos, etc.
Estos importes pueden ser por el total del gasto o por un importe parcial de la misma.
*/

create table fin_movimiento_gasto_referencia
(
	id_fin_movimiento_encabezado bigint not null
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado,
	id_con_gasto_detalle bigint not null
		constraint fk_id_con_gasto_detalle
			references con_gasto_detalle (id),
	importe numeric(18,2) not null,
	id bigserial
		primary key
);