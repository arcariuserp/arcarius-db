/*
    catalogo de contactos de clientes.
    Este es utilizado como catalogo inicial de leads o prostpectos de Arcarius relacionados con el cliente de Publico en general.
    Cuando se conmvierte a clientes llegar a formar parte del ID de cliente al cual ya se le factura
*/

create table cliente_contacto
(
	id bigserial
		constraint pk_id_cliente_contacto
			primary key,
	nombre varchar,
	id_cliente bigint
		constraint fk_id_cliente
			references cliente,
	cargo varchar default ''::character varying,
	departamento varchar default ''::character varying,
	cumple date,
	tel_movil varchar default ''::character varying,
	tel_oficina varchar default ''::character varying,
	tel_fax varchar default ''::character varying,
	tel_casa varchar default ''::character varying,
	tel_radio varchar default ''::character varying,
	correo varchar default ''::character varying,
	correo_alterno varchar default ''::character varying,
	calle varchar default ''::character varying,
	num_ext varchar default ''::character varying,
	num_int varchar default ''::character varying,
	colonia varchar default ''::character varying,
	codigo varchar,
	id_municipio bigint
		constraint fk_id_municipio
			references municipio,
	observaciones text,
	clave varchar default ''::character varying,
	id_estado bigint
		constraint fk_id_estado
			references estado,
	id_pais bigint
		constraint fk_id_pais
			references pais,
	empresa varchar default ''::character varying,
	id_crm_contacto_tipo bigint
		constraint fk_id_crm_contacto_tipo
			references crm_contacto_tipo (id),
	id_rh_empleado bigint
		constraint fk_id_rh_empleado
			references rh_empleado,
	twitter varchar,
	whatsapp varchar,
	id_crm_relacion bigint default 1
		constraint fk_id_crm_relacion
			references crm_relacion (id) match full,
	fecha timestamp default now(),
	id_crm_contacto_clasificacion bigint
		constraint fk_id_crm_contacto_clasificacion
			references crm_contacto_clasificacion (id) match full,
	id_cliente_origen bigint
		constraint fk_id_cliente_origen
			references cliente_origen (id) match full,
	id_cliente_potencial bigint
		constraint fk_id_cliente_potencial
			references cliente_potencial (id) match full,
	id_crm_contacto_nivel bigint
		constraint fk_id_crm_contacto_nivel
			references crm_contacto_nivel (id),
	usuario varchar,
	password varchar,
	id_crm_fase bigint
		constraint fk_id_crm_fase
			references crm_fase (id),
	id_rh_estado_civil bigint
		constraint fk_id_rh_estado_civil
			references rh_estado_civil (id),
	imagen bytea,
	id_sys_idioma bigint default 153 not null
		references sys_idioma (id),
	id_crm_campana bigint
		references crm_campana (id),
	sitioweb varchar default ''::character varying,
	credencial varchar
		constraint uq_credencial
			unique,
	id_rh_empleado_registro bigint default 1 not null
		references rh_empleado,
	id_crm_etiqueta bigint
		references crm_etiqueta (id),
	id_crm_actividad_grupo bigint
		references crm_actividad_grupo (id),
	activo_wa boolean default false,
	id_crm_mensaje_canal bigint
		references crm_mensaje_canal (id)
);