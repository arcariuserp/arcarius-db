
/**
* Table: rh_empleado_capacitacion_imagen
* Description: Imágenes asociadas a capacitaciones de empleados
*/
create table rh_empleado_capacitacion_imagen(
	id bigserial		primary key,
	descripcion varchar,
	id_rh_empleado_capacitacion bigint not null
		constraint fk_id_rh_empleado_capacitacion
			references rh_empleado_capacitacion (id) match full,
	archivo bytea,
	nombre varchar,
	thumbnail bytea
);