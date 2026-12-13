/*
    tabla de consultas para dar acceso al usuario a ejecutar consultas predefinidas, cada consulta tiene un tipo que indica como se mostrara la informacion de la consulta.
    muy parecido a reportes, pero sin la necesidad de tener un archivo jrxml, ya que la consulta se ejecuta directamente en la base de datos y se muestra en la aplicacion.
*/

create table rpt_consultor(
	id bigserial		primary key,
	descripcion varchar,
	consulta text,                  -- query a ejecutarse, puede ser una consulta simple o una consulta con parametros, los parametros se definen en la tabla rpt_parametro y se pasan a la consulta como variables.
	observaciones text,				-- observaciones sobre la consulta, puede ser un texto largo que explique la consulta o cualquier otra informacion relevante
	id_rpt_consultor_tipo bigint default 1 constraint fk_id_rpt_consultor_tipo references rpt_consultor_tipo (id),
	orden varchar,
	icono varchar,
	id_rpt_consultor_medida bigint not null constraint fk_id_rpt_consultor_medida references rpt_consultor_medida (id),
	web boolean,
	consulta2 text,
	colors varchar default '"#2F4F4F","#008080","#2E8B57","#3CB371","#90EE90"'::character varying,
	consulta_datos text default ''::text,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint references rh_empleado (id),
	consulta_detalle text,
	id_padre bigint references rpt_consultor,
	analytics boolean default false not null,		-- columna del modulo analytics
	analytics_config jsonb,							-- columna del modulo analytics
	analytics_version integer default 1 not null,	-- columna del modulo analytics
	analytics_max_rows integer default 10000		-- columna del modulo analytics
);