/*
    Información extra para el encabezado de la venta, se utiliza para almacenar información adicional que no se encuentra en el encabezado principal.
	aqui va informcion de comercio internacional, aduanas, etc.
*/


create table doc_venta_encabezado_extra
(
	id bigserial
		primary key,
	id_doc_venta_encabezado bigint not null
		constraint uq_doc_venta_encabezado
			unique
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado match full,
	texto01 varchar,
	numero01 numeric default 0.00,
	fecha_entrega date,
	fecha_devolucion date,
	id_doc_venta_metodopago bigint
		constraint fk_id_doc_venta_metodopago
			references doc_venta_metodopago (id) match full,
	id_sat_usocfdi bigint default 1
		constraint fk_id_sat_usocfdi
			references sat_usocfdi (id) match full,
	anticipo boolean default false,
	id_sat_tipo_operacion bigint
		constraint fk_id_sat_tipo_operacion
			references sat_tipo_operacion (id) match full,
	id_sat_tipo_comite bigint
		constraint fk_id_sat_tipo_comite
			references sat_tipo_comite (id) match full,
	id_sat_tipo_ambito bigint
		constraint fk_id_sat_tipo_ambito
			references sat_tipo_ambito (id) match full,
	ine_contabilidad varchar,
	id_sat_tipo_relacion bigint
		constraint fk_id_sat_tipo_relacion
			references sat_tipo_relacion (id) match full,
	id_doc_venta_relacion bigint
		constraint fk_id_doc_venta_relacion
			references doc_venta_encabezado match full,
	id_sat_aduana_tipo_operacion bigint
		constraint fk_id_sat_aduana_tipo_operacion
			references sat_aduana_tipo_operacion (id),
	id_sat_aduana_pedimento bigint
		constraint fk_id_sat_aduana_pedimento
			references sat_aduana_pedimento (id),
	id_sat_aduana_certificado bigint
		constraint fk_id_sat_aduana_certificado
			references sat_aduana_certificado (id),
	id_sat_aduana_motivotraslado bigint
		constraint fk_id_sat_aduana_motivotraslado
			references sat_aduana_motivotraslado (id),
	num_certificado_origen varchar,
	num_exportador_confiable varchar,
	id_sat_terminos_internacionales bigint
		constraint fk_id_sat_terminos_internacionales
			references sat_terminos_internacionales (id),
	id_sat_aduana_subdivision bigint
		constraint fk_id_sat_aduana_subdivision
			references sat_aduana_subdivision (id),
	id_crm_prioridad bigint
		constraint fk_id_crm_prioridad
			references crm_prioridad (id),
	informacion1 text,
	confirmacion varchar,
	id_sat_periodicidad bigint
		references sat_periodicidad (id),
	id_sat_meses bigint
		references sat_meses (id),
	id_con_periodo bigint
		references con_periodo (id)
);