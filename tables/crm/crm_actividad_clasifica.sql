/*
    catalogo de tipos de clasificacion de actividades, para poder organizar actividades
+--+-----------+---------------------+
|id|descripcion|icono                |
+--+-----------+---------------------+
|1 |Llamada    |telefono_flecha16.png|
|2 |Reunion    |personas16.png       |
|3 |Tarea      |tareas16.png         |
|4 |Plazo      |tiempo16.png         |
|5 |Correo     |correo16.png         |
|6 |Almuerzo   |comida16.png         |
+--+-----------+---------------------+

*/

create table crm_actividad_clasifica
(
	id bigint not null
		primary key,
	descripcion varchar,
	icono varchar
);