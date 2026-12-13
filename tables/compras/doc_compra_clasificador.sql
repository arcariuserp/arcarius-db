/*
clasificador de compras, las cuales se utilizan para comparaciones contra presupuestos de proyectos
+--+--------------------------+
|id|descripcion               |
+--+--------------------------+
|1 |Materia prima             |
|2 |Consumibles y Gases       |
|3 |Embarques                 |
|5 |Soldadura                 |
|6 |Material Mantenimiento    |
|7 |Material Seguridad Higiene|
|8 |Equipos de Computo        |
+--+--------------------------+

*/

create table doc_compra_clasificador(
	id bigint not null primary key,
	descripcion varchar
);