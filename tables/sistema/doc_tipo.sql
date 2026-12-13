/*
catalogo de documentos por los cuales se pueden generar facturas, ordenes de compra, requisiciones, etc.
estos documetnos forman la parte mas inportante del sistema arcarius, ya que la mayoria de los procesos son creados a partir de estos documentos.
los permisos se asignan a los documentos y estatus de cada uno de estos documentos.

*/

create table doc_tipo
(
	id bigint not null
		primary key,
	descripcion varchar(50) not null
		constraint descripcion
			unique,
	modulo integer,
	folio bigint default 1,
	prefijo varchar,
	id_inv_almacen bigint default 1
		constraint fk_id_inv_almacen
			references inv_almacen,
	id_con_accion bigint,
	id_inv_movimiento_tipo bigint,
	contabiliza boolean,
	id_fin_beneficiario_tipo bigint
		constraint fk_id_fin_beneficiario_tipo
			references fin_beneficiario_tipo (id),
	cheque boolean default false,
	pagocobro boolean default false,
	id_rpt_encabezado bigint
		constraint fk_id_rpt_encabezado
			references rpt_encabezado (id),
	incrementa boolean default true not null,
	id_rpt_encabezado2 bigint
		constraint fk_id_rpt_encabezado2
			references rpt_encabezado (id),
	fecha_inicial date,
	fecha_final date,
	id_doc_tipo2 bigint
		constraint fk_id_doc_tipo
			references doc_tipo,
	archivo bytea,
	numero_aprobacion varchar,
	archivo_nombre varchar,
	anio_aprobacion integer,
	numero_certificado varchar,
	clave varchar,
	id_doc_tipo_afecta bigint
		constraint fk_id_doc_tipo_afecta
			references doc_tipo,
	impresora varchar default ''::character varying,
	folio_final bigint default 999999999,
	id_doc_tipo_comprobante bigint
		constraint fk_id_doc_tipo_comprobante
			references doc_tipo_comprobante (id),
	fecha_vigencia timestamp,
	certificado bytea,
	usuario_pac varchar,
	password_pac varchar,
	maximo numeric default 0,
	minimo numeric default 0,
	folio_inicial bigint default 1,
	id_doc_tipo_comprobante_sat bigint
		constraint fk_id_doc_tipo_comprobante_sat
			references doc_tipo_comprobante_sat (id),
	pac integer default 1,
	pfx bytea,
	pfx_pass varchar,
	modificable boolean default false,
	id_doc_tipo_pac bigint
		constraint fk_id_doc_tipo_pac
			references doc_tipo_pac (id),
	recalcula boolean default false,
	id_conf_empresa bigint default 1 not null,
	comprobante boolean default false,
	cer_pem bytea,
	key_pem bytea,
	multimoneda boolean default false,
	saldo_invertido boolean default false,
	cobro_referencia boolean default false,
	id_fin_moneda bigint
		constraint fk_id_fin_moneda
			references fin_moneda (id) match full,
	id_doc_estatus2 bigint
		constraint fk_id_doc_estatus
			references doc_estatus match full,
	devolucion boolean default false,
	id_conf_sucursal bigint default 1 not null
		constraint fk_id_conf_sucursal
			references conf_sucursal (id) match full,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista (id),
	boleto_inicial bigint default 0,
	boleto_final bigint default 0,
	traspaso boolean default false,
	id_inv_catalogo bigint
		constraint fk_id_inv_catalogo
			references inv_catalogo,
	sunat_firma boolean default false,
	requiere_proyecto boolean default false,
	orden integer default 0,
	copias integer default 1,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado (id),
	mostrar_existencia boolean default false,
	existencias boolean default false
);