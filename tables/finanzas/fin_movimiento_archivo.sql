/*
tabla para almacenar los archivos que se adjuntan a un movimiento financiero, como por ejemplo: facturas, recibos, 
comprobantes de pago, etc.
*/

create table fin_movimiento_archivo
(
	id bigserial
		primary key,
	id_fin_movimiento_encabezado bigint
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado,
	nombre varchar,
	archivo bytea
);