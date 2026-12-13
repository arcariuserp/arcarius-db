/**
* Table: con_activo_odometro
* Description: Tabla para registrar el odómetro de los activos fijos
* asi como las configuraciones de alerta y mantenimiento
*/

create table con_activo_odometro
(
	id bigserial
		primary key,
	id_con_activo bigint not null
		references con_activo (id),
	fecha date,
	observaciones varchar,
	fecha_registro timestamp default now(),
	descripcion varchar,
	intervalo_dias integer,
	fecha_mantenimiento date,
	intervalo_odometro integer,
	dias_alerta integer default 15 not null,
	odometro_alerta numeric(14,2) default 500 not null,
	id_doc_estatus bigint default 1 not null
		references doc_estatus (id),
	ultima_lectura integer default 0,
	ultima_combustible integer default 0,
	ultima_odometro integer default 0
);