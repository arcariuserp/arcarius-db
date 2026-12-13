/*
    tabla de proveedores donde se gestiona la informacion de los proveedores de la empresa, como nombre, direccion, telefono, correo, rfc, etc.
    Estos proveedores son utilizados para compras, gastos, pagos a proveedores y para extintores como los prestadores de servicios.    
*/

create table proveedor
(
	id bigint default nextval('proveedor_id_seq'::regclass) not null
		primary key,
	nombre varchar(255) not null,
	paterno varchar(50),
	materno varchar(50),
	calle varchar(100),
	colonia varchar(100),
	num_ext varchar(32),
	num_int varchar(32),
	correo varchar(100),
	tel_fax varchar,
	tel_oficina varchar,
	tel_movil varchar,
	contacto1 varchar(100),
	contacto2 varchar(100),
	rfc varchar(13) default 'XAXX010101000'::character varying not null,
	id_proveedor_estatus bigint default 1 not null
		constraint fk_id_proveedor_estatus
			references proveedor_estatus (id),
	id_con_catalogo bigint default 1 not null
		constraint fk_id_con_catalogo
			references con_catalogo,
	id_municipio bigint
		constraint fk_id_municipio
			references municipio (id),
	id_proveedor_clasificacion bigint
		constraint fk_id_proveedor_clasificacion
			references proveedor_clasificacion (id),
	codigo varchar,
	dias_credito integer default 0,
	cp varchar,
	descuento numeric default 0,
	limite_credito numeric default 0,
	id_proveedor_tipo bigint
		constraint fk_id_proveedor_tipo
			references proveedor_tipo (id),
	id_proveedor_operacion bigint
		constraint fk_id_proveedor_operacion
			references proveedor_operacion (id),
	id_fiscal varchar,
	nacionalidad varchar,
	twitter varchar,
	whatsapp varchar,
	id_con_gasto_catalogo bigint
		constraint fk_id_con_gastos_catalogo
			references con_gasto_catalogo (id),
	id_proveedor_agrupacion bigint
		constraint fk_id_proveedor_agrupacion
			references proveedor_agrupacion (id) match full,
	curp varchar(18),
	cuenta_destino varchar default ''::character varying,
	id_fin_banco_catalogo bigint,
	id_doc_cobro bigint,
	id_con_catalogo_anticipo bigint
		constraint fk_id_con_catalogo_anticipo
			references con_catalogo match full,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto match full,
	con_saldo numeric default 0.0,
	id_doc_venta_metodopago bigint
		constraint fk_id_doc_venta_metodopago
			references doc_venta_metodopago (id),
	id_sat_usocfdi bigint
		constraint fk_id_sat_usocfdi
			references sat_usocfdi (id),
	id_doc_cobro_sat bigint
		constraint fk_id_doc_cobro_sat
			references doc_cobro_sat (id),
	compragasto integer default 1,
	id_sys_idioma bigint default 153
		references sys_idioma (id),
	id_proveedor_nivel bigint
		references proveedor_nivel (id),
	password varchar default '123'::character varying,
	observaciones varchar default ''::character varying,
	id_sat_regimenfiscal bigint
		references sat_regimenfiscal
		constraint proveedor_id_sat_regimenfiscal_fkey1
			references sat_regimenfiscal,
	ajusta_precio boolean default false,
	web_ajusta_expediente boolean default false,
	web_ajusta_check_list boolean default false,
	csd_cer bytea,
	csd_cer_pem bytea,
	csd_cer_numero varchar,
	csd_key bytea,
	csd_key_pem bytea,
	csd_clave varchar,
	csd_serie_factura varchar default 'FC'::character varying,
	csd_folio_factura integer default 1,
	csd_serie_notacredito varchar default 'NC'::character varying,
	csd_folio_notacredito integer default 1,
	csd_fecha_vence date,
	logo bytea,
	csd_serie_pago varchar default 'PC'::character varying,
	csd_folio_pago integer default 1,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
		constraint proveedor_id_rh_empleado_registro_fkey1
			references rh_empleado,
	motivo_registro varchar,
	url varchar default ''::character varying,
	bloqueo_documento boolean default false,
	constraint unicos
		unique (id, nombre, rfc)
);