/*
    catalogo de tipos de parametros, cada parametro tiene un tipo que indica el tipo de dato que se espera para ese parametro.

    valores:
    1	Texto                   --> simple texto
    2	Numerico                --> simple numero
    3	Fecha                   --> simple fecha
    4	Consulta                --> Lista desplegable con los datos de la consulta, el valor del parametro sera el ID del registro seleccionado
    5	Multiconsulta           --> Lista desplegable con los datos de la consulta, el valor del parametro sera el ID o IDs selecionados del registro
    6	Busqueda                --> muestra una ventana de busqueda con los datos de la consulta, y permite seleccionar un registro, el valor del parametro sera el ID del registro seleccionado
    7	Busqueda Contable       --> muestra una ventana de busqueda de cuentas contables, y permite seleccionar un registro, el valor del parametro sera el ID del registro seleccionado
    8	Busqueda de IDs         --> muestra una ventana de busqueda donde se pueden seleccionar varios registros, el valor del parametro seran el ID de los registros seleccionados

*/

create table rpt_parametro_tipo
(
	id bigint not null
		constraint pk_id_rpt_parametro_tipo
			primary key,
	descripcion varchar,
	tipo varchar
);
