/*
catalogo simple para dar un agrupador a las archivos importados
+--+-----------+
|id|descripcion|
+--+-----------+
|1 |Generico   |
+--+-----------+

*/

create table if not exists doc_venta_archivo_clasificacion(
    id bigserial not null primary key,
    descripcion varchar not null check ( descripcion <> '' )
);