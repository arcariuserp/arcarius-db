/*
    tabla de encabezado de ventas SAT
    aqui van los datos de la factura electronica, como el xml, el sello, el certificado, el uuid, etc.
*/


create table doc_venta_encabezado_sat
(
	id bigserial
		constraint pk_id_doc_venta_encabezado_sat
			primary key,
	id_doc_venta_encabezado bigint not null
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado,
	cadena varchar,
	archivo bytea,
	sello varchar,
	certificado varchar,
	uuid varchar
		constraint uq_doc_venta_encabezado_sat_uuid
			unique,
	sellocfd varchar,
	nocertificadosat varchar,
	sellosat varchar,
	fechatimbrado timestamp,
	acuse varchar,
	version varchar,
	cadenasat varchar,
	acuse_cancela text,
	estatus_cancela varchar,
	rfc_proveedor varchar,
	fecha_cancela timestamp,
	sunat_firma xml,
	estatus_cancelacion varchar,
	estado_documento varchar,
	fecha_consulta varchar,
	constraint uq_doc_venta_encabezado_sat_uuid_folio
		unique (uuid, id_doc_venta_encabezado)
);