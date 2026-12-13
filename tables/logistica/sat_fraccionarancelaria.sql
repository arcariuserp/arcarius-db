/*
    catalogo de fraccion arancelaria
*/

create table sat_fraccionarancelaria
(
	id bigserial
		primary key,
	descripcion varchar,
	fraccion varchar,
	criterio varchar,
	unidad_medida varchar,
	impuesto_importa varchar,
	impuesto_exporta varchar,
	inicial date,
	final date,
	activa boolean default true
);