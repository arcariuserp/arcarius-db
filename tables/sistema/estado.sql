create table estado(
	id bigint default nextval('estado_id_seq'::regclass) not null primary key,
	descripcion varchar(100) not null,
	id_pais bigint constraint fk_id_pais references pais (id),
	clave varchar(2),
	c_estado varchar,
	codigo varchar,
	codigo_ine varchar,
	predeterminado boolean default false
);