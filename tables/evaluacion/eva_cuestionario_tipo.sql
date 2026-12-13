/*
    Catalogo de tipos de evaluaciones y cuestionarios
    ejemlos:

    1	Test de atención y concentración
    2	Test de razonamiento
    3	Test de aptitud espacial
    4	Test de aptitud verbal
    5	Test de aptitud numérica
    6	Vinculados a las funciones ejecutivas

*/


create table eva_cuestionario_tipo
(
	id bigserial
		primary key,
	descripcion varchar
);
