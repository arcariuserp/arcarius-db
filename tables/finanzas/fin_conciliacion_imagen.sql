/*
    tabla para almacenar las imagenes de las conciliaciones bancarias, se utiliza para poder tener
    un control de las archivos o estados de cuenta que se suben a la conciliacion y poder tener 
    un respaldo de las mismas.
*/

create table fin_conciliacion_imagen
(
	id bigserial
		constraint pk_id_fin_conciliacion_imagen
			primary key,
	id_fin_conciliacion bigint not null
		constraint fk_id_fin_conciliacion
			references fin_conciliacion,
	descripcion varchar,
	imagen bytea,
	nombre_archivo varchar,
	tumbnail bytea
);