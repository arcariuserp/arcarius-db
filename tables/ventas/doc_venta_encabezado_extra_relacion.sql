/*
    tabla para relacionar los documentos de venta con sus documentos relacionados, por ejemplo: una factura con su nota de crédito o una nota de crédito con su factura.
	de aqui salen las relaciones de documentos para el CFDI 4.0, que se guardan en el encabezado extra de la venta.
*/

create table doc_venta_encabezado_extra_relacion
(
	id bigserial
		primary key,
	id_doc_venta_encabezado_extra bigint not null
		constraint fk_id_doc_venta_encabezado_extra
			references doc_venta_encabezado_extra (id),
	id_doc_venta_encabezado bigint not null
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	id_sat_tipo_relacion bigint
		constraint fk_id_sat_tipo_relacion
			references sat_tipo_relacion (id),
	constraint doc_venta_encabezado_extra_re_id_doc_venta_encabezado_extra_key
		unique (id_doc_venta_encabezado_extra, id_doc_venta_encabezado)
);