/*
Catalogo de empresas que pueden existir dentro de una base de datos.
Normalmente solo existe una sola empresa.
*/

create table conf_empresa
(
	nombre varchar,
	calle varchar,
	num_ext varchar,
	num_int varchar,
	colonia varchar,
	estado varchar,
	codigo varchar,
	pais varchar,
	id bigint default nextval('conf_empresa_id_seq'::regclass) not null
		constraint pk_id_conf_empresa
			primary key,
	rfc varchar(13),
	contador varchar,
	administrador varchar,
	localidad varchar,
	municipio varchar,
	regimen varchar,
	cedula varchar,
	director varchar,
	representante varchar,
	observaciones varchar,
	nombrecomercial varchar,
	autoriza varchar,
	numero varchar default ''::character varying,
	registro_patronal varchar,
	estatus integer default 1,
	id_conf_empresa_estatus bigint default 1
		constraint fk_id_conf_empresa_estatus
			references conf_empresa_estatus (id) match full,
	id_rh_puesto_riesgo bigint
		constraint fk_id_rh_puesto_riesgo
			references rh_puesto_riesgo (id) match full,
	curp varchar,
	id_sat_regimenfiscal bigint
		constraint fk_id_sat_regimenfiscal
			references sat_regimenfiscal match full,
	identificador varchar,
	id_conf_empresa_union bigint
		constraint fk_id_conf_empresa_union
			references conf_empresa_union (id),
	id_municipio bigint
		constraint fk_id_municipio
			references municipio,
	representante_rfc varchar(13),
	representante_curp varchar(18),
	id_pais bigint
		references pais,
	prueba boolean default false,
	aviso_privacidad text,
	id_conf_origen_recursos bigint default 1 not null
		references conf_origen_recursos (id),
	fonacot varchar default ''::character varying,
	ss varchar default ''::character varying,
	camara varchar default ''::character varying,
	comision varchar default ''::character varying,
	id_colonia bigint
		references colonia (id),
	fiel_pfx bytea,
	fiel_pass varchar,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado,
	fiel_cer bytea,
	fiel_key bytea
);