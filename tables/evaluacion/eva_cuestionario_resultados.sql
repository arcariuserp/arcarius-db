/*
    tabla dondes se guardan los resultados de los cuestionarios
*/

create table eva_cuestionario_resultados
(
	id bigint default nextval('eva_cuestionario_empleado_id_seq'::regclass) not null
		constraint eva_cuestionario_empleado_pkey
			primary key,
	id_eva_cuestionario bigint not null
		constraint eva_cuestionario_empleado_id_eva_cuestionario_fkey
			references eva_cuestionario,
	id_rh_empleado bigint
		constraint eva_cuestionario_empleado_id_rh_empleado_fkey
			references rh_empleado,
	fecha timestamp default now(),
	respuesta jsonb,
	id_cliente bigint
		constraint eva_cuestionario_empleado_id_cliente_fkey
			references cliente
		constraint eva_cuestionario_empleado_id_cliente_fkey1
			references cliente,
	id_proveedor bigint
		constraint eva_cuestionario_empleado_id_proveedor_fkey
			references proveedor
		constraint eva_cuestionario_empleado_id_proveedor_fkey1
			references proveedor,
	id_clb_membresia_contacto bigint
		constraint eva_cuestionario_empleado_id_clb_membresia_contacto_fkey
			references clb_membresia_contacto (id)
		constraint eva_cuestionario_empleado_id_clb_membresia_contacto_fkey1
			references clb_membresia_contacto (id),
	id_hos_paciente bigint
		constraint eva_cuestionario_empleado_id_hos_paciente_fkey
			references hos_paciente (id)
		constraint eva_cuestionario_empleado_id_hos_paciente_fkey1
			references hos_paciente (id),
	id_cliente_contacto bigint
		constraint eva_cuestionario_empleado_id_cliente_contacto_fkey
			references cliente_contacto (id)
		constraint eva_cuestionario_empleado_id_cliente_contacto_fkey1
			references cliente_contacto (id),
	id_pe_alumno bigint
		constraint eva_cuestionario_empleado_id_pe_alumno_fkey
			references pe_alumno (id),
	archivo bytea,
	fecha_registro timestamp default now()
);