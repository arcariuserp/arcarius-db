/*
    tabla de catalogo o clasificaicon de productos
    id_patre es el id del catalogo padre, si es 0 es catalogo raiz
*/

create table inv_catalogo(
    id bigint default nextval('inv_catalogo_id_seq'::regclass) not null primary key,
	descripcion varchar(255) not null,
	id_padre bigint not null,
	barra boolean default false not null,       -- indica si el catalogo es de tipo barra para punto de venta
	imagen bytea,
	impresora varchar,                          -- indica nombre de impresora para impresion de ticket
	comision numeric default 0.0,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint references rh_empleado (id)
);