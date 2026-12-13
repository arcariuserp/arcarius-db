/*
tabla principal para registro de las nominas
estas se pueden crear por departamento o proyecto 
*/

create table nom_nomina
(
	id bigint not null
		primary key,
	descripcion varchar,
	id_rh_tabla bigint
		constraint fk_id_rh_tabla
			references rh_tabla (id),
	id_nom_periodo bigint not null,
	id_rh_departamento bigint
		constraint fk_id_rh_departamento
			references rh_departamento,
	empleados boolean default false not null,
	id_con_poliza_encabezado bigint
		constraint fk_id_con_poliza_encabezado
			references con_poliza_encabezado,
	id_nom_nomina_tipo bigint
		constraint fk_id_nom_nomina_tipo
			references nom_nomina_tipo (id),
	id_doc_estatus bigint default 1
		constraint fk_id_doc_estatus
			references doc_estatus,
	fecha_pago date,
	id_nom_nomina_certificado bigint default 1
		constraint fk_id_nom_nomina_certificado
			references nom_nomina_certificado (id),
	id_fin_moneda bigint default 101
		constraint fk_id_fin_moneda
			references fin_moneda,
	fecha timestamp default now(),
	id_conf_empresa bigint default 1
		constraint fk_id_conf_empresa
			references conf_empresa (id),
	id_crm_proyecto bigint
		constraint fk_id_crm_proyecto
			references crm_proyecto match full,
	id_con_periodo bigint
		constraint fk_id_con_periodo
			references con_periodo match full,
	id_doc_venta_encabezado bigint
		constraint fk_id_doc_venta_encabezado
			references doc_venta_encabezado match full,
	id_sat_nomina_tipo bigint default 1
		constraint fk_id_sat_nomina_tipo
			references sat_nomina_tipo (id) match full,
	salario numeric default 0.00,
	sdi numeric default 0.00,
	dias numeric default 0.00,
	id_doc_cobro_sat bigint
		constraint fk_id_doc_cobro_sat
			references doc_cobro_sat (id),
	afectacion date default CURRENT_DATE
);