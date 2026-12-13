/*
    Tabla de listas de distribucion de centros de costos
    ejemplos:

    select
        cc_lista.descripcion,
        cc_catalogo.descripcion as centro_costo,
        cc_lista_distribucion.porcentaje
    from cc_lista
        inner join cc_lista_distribucion on cc_lista_distribucion.id_cc_lista = cc_lista.id
        inner join cc_catalogo on cc_catalogo.id = cc_lista_distribucion.id_cc_catalogo;

+-----------+------------+----------+
|descripcion|centro_costo|porcentaje|
+-----------+------------+----------+
|Cancun     |Cancun      |100       |
|Chihuahua  |Chihuahua   |100       |
|Generica   |Generico    |100       |
|Qro-Cancun |Cancun      |40        |
|Qro-Cancun |Generico    |60        |
+-----------+------------+----------+

*/

create table cc_lista
(
	id bigserial
		constraint pk_id_cc_lista
			primary key,
	descripcion varchar,
	orden_compra boolean default false,
	cuenta boolean
);