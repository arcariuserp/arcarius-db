/*
catalogo de registros patronales en caso de tener mas de 1
*/

create table conf_registro_patronal
(
	id bigserial
		primary key,
	id_rh_puesto_riesgo bigint not null
		references rh_puesto_riesgo,
	id_conf_registro_fraccion bigint not null
		references conf_registro_fraccion,
	registro varchar(11),
	codigo_postal varchar(5),
	localidad varchar,
	certificado bytea,
	llave bytea,
	clave varchar,
	fecha_inicial timestamp,
	fecha_final timestamp,
	id_conf_empresa bigint references conf_empresa(id) default 1
);
