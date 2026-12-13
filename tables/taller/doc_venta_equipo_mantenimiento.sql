/*
tabla para gestionar hasta 4 grupos de informacion relacionados a las horas de servicio y fecha del servicio.
Esto quiere decir que el servicio se deberá hacer a un determinado tiempo cunatificado en horas o a un fecha determinada.
Asi mismo se relaciona con el catalogo de equipos.
*/

create table doc_venta_equipo_mantenimiento
(
	id bigserial
		primary key,
	id_doc_venta_encabezado bigint not null
		references public.doc_venta_encabezado (id)
			on delete cascade,
	id_tal_equipo bigint not null
		references public.tal_equipo (id),
	orden integer default 1 not null
		constraint doc_venta_equipo_mantenimiento_orden_check
			check (orden > 0),
	servicio_1_horas integer
		constraint doc_venta_equipo_mantenimiento_servicio_1_horas_check
			check ((servicio_1_horas IS NULL) OR (servicio_1_horas >= 0)),
	servicio_1_fecha date,
	servicio_2_horas integer
		constraint doc_venta_equipo_mantenimiento_servicio_2_horas_check
			check ((servicio_2_horas IS NULL) OR (servicio_2_horas >= 0)),
	servicio_2_fecha date,
	servicio_3_horas integer
		constraint doc_venta_equipo_mantenimiento_servicio_3_horas_check
			check ((servicio_3_horas IS NULL) OR (servicio_3_horas >= 0)),
	servicio_3_fecha date,
	servicio_4_horas integer
		constraint doc_venta_equipo_mantenimiento_servicio_4_horas_check
			check ((servicio_4_horas IS NULL) OR (servicio_4_horas >= 0)),
	servicio_4_fecha date,
	fecha_registro timestamp default now() not null,
	id_rh_empleado_registro bigint
		references public.rh_empleado (id),
	constraint uq_doc_venta_equipo_mantenimiento
		unique (id_doc_venta_encabezado, id_tal_equipo)
);

create index ix_doc_venta_equipo_mantenimiento_documento
	on doc_venta_equipo_mantenimiento (id_doc_venta_encabezado, orden);

create index ix_doc_venta_equipo_mantenimiento_equipo
	on doc_venta_equipo_mantenimiento (id_tal_equipo);

