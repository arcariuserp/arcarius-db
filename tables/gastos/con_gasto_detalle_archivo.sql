/*
    tabla para gestionar los archivos adjuntos a los detalles de gasto
    por ejemplo, un archivo PDF y XML que respalda un recibo de gasto.
*/

create table con_gasto_detalle_archivo
(
	id bigserial
		constraint pk_id_con_gasto_detalle_archivo
			primary key,
	id_con_gasto_detalle bigint
		constraint fk_id_con_gasto_detalle
			references con_gasto_detalle,
	nombre varchar,
	archivo bytea
);