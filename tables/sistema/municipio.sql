create table municipio(
    id bigint default nextval('municipio_id_seq'::regclass) not null constraint pk_id_municipio primary key,
	descripcion varchar(255) not null,
	id_estado bigint not null constraint fk_id_estado references estado (id),
	id2 bigint,
	predeterminado boolean default false,
	c_municipio varchar default ''::character varying
);