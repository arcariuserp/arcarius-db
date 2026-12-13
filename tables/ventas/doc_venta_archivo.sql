/*
tabla para almacenar diferentes tipos de archivos relacionados con encabezado de venta.
pueden ser cotizaciones, contratos, imagenes, etc. 
Se puede clasificar el tipo de archivo con la tabla doc_venta_imagen_clasificacion.
*/

create table doc_venta_archivo(
	id bigserial primary key,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	nombre varchar,
	archivo bytea,
	fecha timestamp default now(),
	observaciones varchar,
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	tumbnail bytea,
	id_doc_venta_archivo_clasificacion bigint not null
		references doc_venta_archivo_clasificacion ()
);

