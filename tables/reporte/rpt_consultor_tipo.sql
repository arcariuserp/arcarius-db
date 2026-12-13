/*
    catalogo de tipos de consultas, para poder clasificar las consultas y poder generar reportes por tipo de consulta.

    Valores:
    1	Barras
    2	Pie
    3	Dona
    4	Lineas
    5	Tabla
    6	Barra y Linea
    7	Echarts Apache
    8	Exportacion         --> Identifica las consultas que se pueden utilizar dentro del componente de EXPORTAR 
    9	Tarjeta
    10	Odometro
    11	Diagrama
    12	Chart.js
    13	Barra Apilada
    14	ngx-datatable

*/

create table rpt_consultor_tipo
(
	id bigint not null
		primary key,
	descripcion varchar
);