/*
    catalgo de clientes 
*/

create table cliente(
	id bigint not null primary key,
	codigo varchar,
    nombre varchar not null,
	paterno varchar,
	materno varchar,
	calle varchar,
	colonia varchar,
	num_ext varchar,
	num_int varchar,
	tipo integer,
	correo varchar,
	password text,
	tel_movil varchar,
	contacto1 varchar,
	contacto2 varchar,
	rfc varchar default 'XAXX010101000'::character varying not null,
	estatus bigint not null references cliente_estatus (id),
	id_con_catalogo bigint default 1 not null references con_catalogo,
	id_cliente_clasifica bigint not null references cliente_clasifica (id),
	referencia_bancaria varchar default ''::character varying,
	id_con_catalogo_anticipo bigint default 1  references con_catalogo,
	observaciones text,
	id_sat_regimenfiscal bigint references sat_regimenfiscal (id),
	id_rh_empleado_registro bigint references rh_empleado (id)
);