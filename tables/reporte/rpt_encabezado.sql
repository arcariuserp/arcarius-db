/*
    catalogo de reportes, cada reporte tiene un encabezado que contiene la información general del reporte y un detalle que contiene la información específica del reporte.
    la columna id_padre permite crear una jerarquía de reportes, donde un reporte puede tener varios reportes hijos.
*/

create table rpt_encabezado(
	id bigint not null constraint pk_id_rpt_encabezado primary key,
	descripcion varchar constraint uq_rpt_descripcion unique,
	archivoxml bytea,                                                   -- Almacena el archivo jrxml del reporte, que contiene el reporte de JasperReports
	id_padre bigint constraint fk_id_padre references rpt_encabezado,
	archivo bytea,                                                      -- Almacen otros archivos como puede ser un docx para ser usado como platilla para crear otros reportes
	nombre varchar,                                                     -- Nombre del archivo del reporte, que puede ser usado para identificar el reporte en la aplicación
	ruta varchar,                                                       -- Ruta del archivo del reporte, que puede ser usado para identificar el reporte dentro de las carpeta del usuario que lo importo
	informacion text                                                    -- Almacena información adicional del reporte, como puede ser la descripción del reporte, el autor, la fecha de creación, etc.
);