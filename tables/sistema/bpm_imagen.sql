/*
    tabla para almacenar los diagramas de BPM, en formato json
    el diagrama se puede relacionar con un cliente o un proyecto
*/

create table bpm_imagen(
	id bigserial primary key,
	id_cliente bigint references cliente,
	descripcion varchar,
	imagen bytea,               -- Almacena la imagen del diagrama en formato binario
	nombre_archivo varchar,
	diagrama json,              -- Almacena el diagrama en formato JSON de syncfusion
	id_crm_proyecto bigint references crm_proyecto,
	version varchar default 'Version 1.0'::character varying,
	id_rh_empleado_registro bigint,
	fecha_registro timestamp default now()
);
