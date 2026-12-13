/*
    tabla para gestionar el estatus de los detalles de gasto.
    la tabla con_gasto_estatus, gestiona los estatus a nivel global del gastos 
    y la tabla con_gasto_detalle_estatus, solo a nivel detalle.

    Esto pasa porque gastos o comprobantes que pueden estar a nombre de diferentes proveedores 
    y se pueden pagar por separado, ahi los estatus a nivel detalle son utilizados.
    Hasta que todos los estatus del detalle estan en 5 (PAGADO) el estatus del encabezado pasa a pagado 5 (PAGADO)
    
*/

create table con_gasto_detalle_estatus
(
	id bigserial
		primary key,
	id_con_gasto_detalle bigint not null
		constraint fk_id_con_gasto_detalle
			references con_gasto_detalle,
	id_doc_estatus bigint default 1 not null
		constraint fk_id_doc_estatus
			references doc_estatus,
	id_rh_empleado bigint not null
		constraint fk_id_rh_empleado
			references rh_empleado,
	fecha timestamp default now() not null,
	descripcion varchar,
	referencia varchar,
	id_doc_estatus_causa bigint,
	id_fin_movimiento_gasto_referencia bigint
		constraint fk_id_fin_movimiento_gasto_referencia
			references fin_movimiento_gasto_referencia (id)
);