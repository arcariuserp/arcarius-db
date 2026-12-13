/*
tabla para rtegistro de los movimientos del bancos, los cuales son importados mediante archivos de texto o csv, 
y que se comparan con los movimientos de la empresa para poder conciliar los movimientos bancarios.
Estos movimientos pueden ser de cualquier tipo, ya sea de cargo o abono
*/

create table fin_estado_cuenta
(
	id bigserial
		constraint pk_id_fin_estado_cuenta
			primary key,
	fecha date not null,
	referencia varchar,
	cargo numeric default 0 not null,
	abono numeric default 0 not null,
	id_fin_movimiento_encabezado bigint
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado,
	id_fin_conciliacion bigint
		constraint fk_id_fin_conciliacion
			references fin_conciliacion,
	observaciones varchar
);