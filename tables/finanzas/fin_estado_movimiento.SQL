/*
tabla para registrar los movimientos que se generan a partir de la conciliación de los movimientos bancarios con los 
movimientos de la empresa.
Se relaciona el movivimeinto financiero con el movimiento del estado de cuenta bancario, para poder tener un control 
de los movimientos que se han conciliado y los que no.
*/

create table fin_estado_movimiento
(
	id bigserial
		primary key,
	id_fin_movimiento_encabezado bigint not null
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado match full,
	id_fin_estado_cuenta bigint not null
		constraint fk_id_fin_estado_cuenta
			references fin_estado_cuenta match full
);