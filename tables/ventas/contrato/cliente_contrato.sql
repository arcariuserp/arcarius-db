/*
    tabla para crear los contratos de los clientes
    la columna archivo es para guardar el contrato docx o microsoft word
*/

create table cliente_contrato(
	id bigserial primary key,
	descripcion varchar,
	contrato text,      -- texto del contrato en html, quedaria obsoleto para usar archivos word docx
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint references rh_empleado,
	archivo bytea
);