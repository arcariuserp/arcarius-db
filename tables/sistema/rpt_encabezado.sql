/*
    Catalogo de reportes 
*/


create table rpt_encabezado(
	id bigint not null primary key,
	descripcion varchar constraint uq_rpt_descripcion unique,
	archivoxml bytea,
	id_rpt_modulo bigint references rpt_modulo (id),
	id_padre bigint references rpt_encabezado,
	id_rpt_masivo_consulta bigint references rpt_masivo_consulta (id),
	final boolean default true,
	archivo bytea,      -- archivo de plantilla en formato word, utilizado para contratos de rrh
	nombre varchar,     -- nombre del archivo en formato word, utilizado para contratos de rrh
	informacion text
);