/*
    catalogo de instructores de capacitacion
*/

create table rh_capacitacion_instructor(
	id bigserial primary key,
	descripcion varchar,
	id_proveedor bigint references proveedor,
	id_rh_empleado bigint references rh_empleado,
	id_rh_capacitacion_especialidad bigint references rh_capacitacion_especialidad (id),
	consulta boolean default false,
	cedula varchar default ''::character varying,
	certificado varchar default ''::character varying,
	tel_radio varchar default ''::character varying,
	tel_casa varchar default ''::character varying,
	tel_movil varchar default ''::character varying,
	correo varchar default ''::character varying,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint references rh_empleado
);