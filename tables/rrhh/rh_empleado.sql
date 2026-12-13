-- Tabla: rh_empleado
-- Módulo: Recursos Humanos
-- Propósito: Catálogo principal de empleados.
-- Estado: REFERENCIA MÍNIMA. La tabla real contiene más columnas.
-- tumbnail: minifoto del empleado, para mostrar en la interfaz de usuario.

create table rh_empleado
(
	id bigint default nextval('rh_empleado_id_seq'::regclass) not null
		constraint uq_id
			primary key,
	nombre varchar(100) not null,
	paterno varchar(100),
	materno varchar(100),
	calle varchar(150),
	colonia varchar(150),
	num_int varchar(10),
	num_ext varchar(10),
	tel_dom varchar(20),
	tel_movil varchar(20),
	id_rh_departamento bigint
		constraint fk_id_rh_departamento
			references rh_departamento (id),
	id_rh_puesto bigint
		constraint fk_id_rh_puesto
			references rh_puesto,
	ingreso varchar(50),
	correo varchar(45),
	nss varchar(25),
	rfc varchar(25),
	curp varchar(25),
	id_sexo bigint,
	id_estado bigint,
	id_entidad bigint,
	umf varchar(10),
	padre varchar(50),
	madre varchar(50),
	vendedor boolean default false,
	password varchar(20),
	usuario varchar(30)
		constraint uq_usuario
			unique
		constraint ck_usuario
			check ((usuario)::text <> ''::text),
	fecha_ingreso date,
	fecha_nacimiento date,
	id_con_catalogo bigint
		constraint fk_id_con_catalogo
			references con_catalogo (id),
	id_municipio bigint,
	salario numeric default 0 not null,
	huella bytea,
	imagen bytea,
	id_rh_estatus bigint
		constraint fk_id_rh_estatus
			references rh_estatus (id),
	id_cliente bigint
		constraint fk_id_cliente
			references cliente,
	smtp varchar default ''::character varying,
	pop3 varchar default ''::character varying,
	correo_usuario varchar default ''::character varying,
	correo_clave varchar default ''::character varying,
	propina_fija numeric default 0,
	cp varchar,
	correo_puerto_pop3 integer default 110,
	correo_puerto_smtp integer default 25,
	correo_direccion varchar default ''::character varying,
	correo_nombre varchar,
	id_rh_clasificacion bigint
		constraint fk_id_rh_clasificacion
			references rh_clasificacion,
	id_rh_grado bigint
		constraint fk_id_rh_grado
			references rh_grado (id),
	correo_tipo integer default 1,
	autenticacion boolean default true not null,
	id_cc_lista bigint
		constraint fk_id_cc_lista
			references cc_lista,
	ssl_pop boolean default false,
	ssl_smtp boolean default false,
	horario boolean default false,
	id_inv_producto bigint
		constraint fk_id_inv_producto
			references inv_producto (id),
	mo_porcentaje numeric default 0 not null
		constraint ck_mo
			check ((mo_porcentaje >= (0)::numeric) AND (mo_porcentaje <= (100)::numeric)),
	firma text,
	id_conf_empresa bigint default 1
		constraint fk_conf_empresa
			references conf_empresa (id),
	id_fin_banco_catalogo bigint
		constraint fk_id_fin_banco_catalogo
			references fin_banco_catalogo (id),
	sucursal varchar,
	cuenta_banco varchar,
	correo_personal varchar,
	clabe varchar,
	id_doc_cobro bigint
		constraint pk_id_doc_cobro
			references doc_cobro,
	minutos integer default 0,
	id_proveedor bigint
		constraint fk_id_proveedor
			references proveedor match full,
	twitter varchar,
	whatsapp varchar,
	codigo varchar,
	id_menu_idioma bigint default 1
		constraint fk_id_menu_idioma
			references menu_idioma (id),
	rfid varchar default ''::character varying,
	capacidades text default ''::text,
	tls boolean default false,
	tel_referencia1 varchar,
	tel_referencia2 varchar,
	observaciones text,
	id_cliente_domicilio bigint
		constraint fk_id_cliente_domicilio
			references cliente_domicilio (id) match full,
	id_rh_estado_civil bigint
		constraint fk_id_rh_estado_civil
			references rh_estado_civil (id) match full,
	fondofijo numeric default 0.00,
	creditoinfonavit varchar default ''::character varying,
	sindicalizado boolean default false,
	id_conf_sucursal bigint default 1
		constraint fk_id_conf_sucursal
			references conf_sucursal (id) match full,
	id_rh_puesto_riesgo bigint,
	horas_dia numeric default 8.0,
	dias_semana numeric default 7.0,
	dias_periodo numeric default 7.0,
	id_periodo_semana bigint default 0
		constraint fk_id_periodo_semana
			references periodo_semana (id) match full,
	nacionalidad varchar,
	id_con_catalogo_anticipo bigint
		constraint fk_id_con_catalogo_anticipo
			references con_catalogo (id) match full,
	id_rh_salario_cotiza bigint
		constraint fk_id_rh_salario_cotiza
			references rh_salario_cotiza (id),
	id_sat_usocfdi bigint default 22
		constraint fk_id_sat_usocfdi
			references sat_usocfdi (id),
	id_doc_venta_metodopago bigint default 1
		constraint fk_id_doc_venta_metodopago
			references doc_venta_metodopago (id),
	tarjeta_banco varchar default ''::character varying,
	fonacot_cuenta varchar default ''::character varying,
	con_saldo numeric default 0.0,
	logistica boolean default false,
	esposa varchar,
	id_hos_tipo_sangre bigint,
	contacto1 varchar,
	contacto2 varchar,
	vacaciones_disfrutadas numeric default 0.00,
	nomina_porcentaje numeric default 100
		constraint rh_empleado_nomina_porcentaje_check
			check ((nomina_porcentaje >= (0)::numeric) AND (nomina_porcentaje <= (100)::numeric)),
	imagen_firma bytea,
	id_rh_perfiles_acceso bigint
		references rh_perfiles_acceso (id),
	fonacot varchar,
	afore varchar,
	id_rpt_tablero_detalle bigint
		references rpt_tablero_detalle (id),
	id_nom_prestacion bigint
		references nom_prestacion (id),
	licencia varchar,
	licencia_vence date,
	id_rh_licencia_tipo bigint
		references rh_licencia_tipo (id),
	id_sat_regimenfiscal bigint
		references sat_regimenfiscal (id)
		constraint rh_empleado_id_sat_regimenfiscal_fkey1
			references sat_regimenfiscal (id),
	correo_enviados varchar default ''::character varying,
	id_rh_talla_calzado bigint
		references rh_talla_calzado (id),
	id_rh_talla_cintura bigint
		references rh_talla_cintura (id),
	id_rh_talla_largo bigint
		references rh_talla_largo (id),
	id_rh_talla_camisa bigint
		references rh_talla_camisa (id),
	id_rh_talla_mano bigint
		references rh_talla_mano (id),
	id_rh_talla_faja bigint
		references rh_talla_faja (id),
	id_fin_agrupador bigint
		references fin_agrupador (id),
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
		constraint rh_empleado_id_rh_empleado_registro_fkey1
			references rh_empleado,
	access_token text,
	refresh_token text,
	token_expiry timestamp,
	maritimo varchar,
	maritimo_vence date,
	id_rh_maritimo_tipo bigint
		references rh_maritimo_tipo (id),
	maritimo_emision date,
	imagen_firma_autografa bytea,
	tumbnail bytea,
	id_zona_horaria bigint references sistema.zona_horaria(id)
);