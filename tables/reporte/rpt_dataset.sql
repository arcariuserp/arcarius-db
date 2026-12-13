/**
tablas de registro de dataset que tiene el control de las vistas que pueden er utilizadas por los usuarios
tabla: rpt_dataset. Tiene el catalogo de vistas disponible
tabla: rpt_dataset_campo. Tiene la definicion de las columnas de la vista.
tabla: rpt_dataset_empleado. Tiene el permiso para usarla por determinado empleado (usuario).
 */

create table rpt_dataset(
	id bigserial primary key,
	descripcion varchar(180) not null constraint uq_rpt_dataset_descripcion unique,
	observaciones text,
	vista varchar(180) not null
		constraint ck_rpt_dataset_vista_tablero
			check ((vista)::text ~ '^tablero[.]vw_ds_[a-z0-9_]+$'::text),
	orden smallint default 0 not null,
	activo boolean default true not null
);

comment on table rpt_dataset is 'Dataset basado en vista PostgreSQL, autorizado y configurable para el explorador del Consultor.';


create table rpt_dataset_campo(
	id bigserial primary key,
	id_rpt_dataset bigint not null references rpt_dataset,
	campo varchar(120) not null,
	descripcion varchar(180) not null,
	tipo_dato varchar(20) default 'text'::character varying not null
		constraint ck_rpt_dataset_campo_tipo
			check ((tipo_dato)::text = ANY ((ARRAY['text'::character varying, 'number'::character varying, 'date'::character varying, 'currency'::character varying])::text[])),
	visible boolean default true not null,
	filtrable boolean default false not null,
	multiple boolean default false not null,
	orden smallint default 0 not null,
	opciones jsonb,
	agrupable boolean default true not null,
	agregable boolean default true not null,
	agregaciones jsonb default '["count"]'::jsonb not null
		constraint ck_rpt_dataset_campo_agregaciones_json
			check (jsonb_typeof(agregaciones) = 'array'::text),
	constraint uq_rpt_dataset_campo
		unique (id_rpt_dataset, campo)
);

comment on table rpt_dataset_campo is 'Campos permitidos de cada dataset; controla visibilidad, filtros y opciones.';
comment on column rpt_dataset_campo.agrupable is 'Permite utilizar el campo dentro de GROUP BY en el explorador.';
comment on column rpt_dataset_campo.agregable is 'Permite aplicar funciones de agregacion autorizadas al campo.';
comment on column rpt_dataset_campo.agregaciones is 'Lista JSON de funciones permitidas: sum, avg, count, max y min.';


create table rpt_dataset_empleado(
	id bigserial primary key,
	id_rh_empleado bigint not null references rh_empleado,
	id_rpt_dataset bigint not null references rpt_dataset,
	constraint uq_rpt_dataset_empleado unique (id_rh_empleado, id_rpt_dataset)
);

create index idx_rpt_dataset_empleado_usuario_dataset
	on rpt_dataset_empleado (id_rh_empleado, id_rpt_dataset);
