/**
tabla de posibles topos de divisiones
donde las divisiones son una manera de poder dividir los productos y tener mas opciones
sobre un solo producto,
por ejempo:
Producto: Placa
    Division: Material = Catalogo: NEOPRENO

|3 |Tipo de cara     |D03  |2024-05-08 20:53:41.929872|
|4 |Tamaño           |D04  |2024-05-08 20:53:41.929872|
|5 |Longitud de Rosca|D05  |2024-05-08 20:53:41.929872|
|6 |Serie            |D06  |2024-05-08 20:53:41.929872|
+--+-----------------+-----+--------------------------+

 */

create table inv_division(
	id bigserial
		primary key,
	descripcion varchar,
	orden varchar default '0'::character varying,
	fecha_registro timestamp default now(),
	id_rh_empleado_registro bigint
		references rh_empleado
);

-- Catalogo de divisiones, los cuales son opciones para seleccionar en cada producto
create table inv_division_catalogo(
	id bigserial primary key,
	id_inv_division bigint not nullreferences inv_division (id),
	descripcion varchar constraint uq_descripcion unique,
	valor numeric default 0.00,
	activa boolean default true
);

-- Relaciones entre el producto y el catalogo de divisiones
create table inv_producto_division(
	id bigserial primary key,
	id_inv_producto bigint not null references inv_producto (id),
	id_inv_division_catalogo bigint references inv_division_catalogo
);