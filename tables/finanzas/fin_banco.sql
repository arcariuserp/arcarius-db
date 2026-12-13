/*
catalogo de bancos, sucursales y cuentas bancarias, se utiliza para tener registro de los 
bancos con los que se tiene relación y poder tener control de las cuentas bancarias de la empresa.
utilizado para poder generar los movimientos financieros de cobro y pago, así como para poder
hacer conciliaciones bancarias y poder generar los reportes de bancos y cuentas bancarias.
*/


create table fin_banco
(
	id bigint not null
		constraint pk_id_fin_banco
			primary key,
	descripcion varchar(255) not null,
	folio bigint not null,
	banco varchar not null,
	sucursal varchar,
	telefono varchar,
	ejecutivo varchar(255),
	id_fin_banco_cuenta_tipo bigint not null
		constraint fk_id_fin_banco_cuenta_tipo
			references fin_banco_cuenta_tipo (id),
	id_fin_moneda bigint not null
		constraint fk_id_fin_moneda
			references fin_moneda (id),
	fecha date not null,
	limite_credito numeric default 0 not null,
	id_con_catalogo bigint not null
		constraint fk_id_con_catalogo
			references con_catalogo,
	saldo numeric(18,2) default 0 not null,
	cuenta varchar,
	clabe varchar,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista (id),
	id_fin_banco_catalogo bigint
		constraint fk_id_fin_banco_catalogo
			references fin_banco_catalogo (id) match full,
	id_fin_estado_estructura bigint
		constraint fk_id_fin_estado_estructura
			references fin_estado_estructura (id) match full,
	comision varchar default '(__IMPORTE__*0.00)'::character varying,
	funcion_nomina text default ''::text,
	extension_nomina text default ''::text,
	rfc varchar(13) default 'XAX010101000'::character varying,
	activo boolean,
	con_saldo numeric default 0.0,
	id_fin_banco_clasifica bigint default 1
		constraint fk_id_fin_banco_clasifica
			references fin_banco_clasifica (id),
	identificador varchar default ''::character varying,
	swift varchar default ''::character varying,
	id_conf_empresa bigint default 1 not null
		references conf_empresa (id),
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);