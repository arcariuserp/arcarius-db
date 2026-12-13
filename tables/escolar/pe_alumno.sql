/*
    catalogo de alumnos
+--+---------+-------+-------+----+----------+-----+-------+-------+---------+------------+----+---------+----+----------+-----+-----+------------+---------+--------------+-----------+---------------------+--------------------+
|id|nombre   |paterno|materno|rfc |curp      |calle|num_ext|num_int|colonia  |id_municipio|sexo|matricula|beca|id_cliente|clave|cp   |id_pe_alumno|tel_movil|id_rh_empleado|procedencia|id_estado_procedencia|correo              |
+--+---------+-------+-------+----+----------+-----+-------+-------+---------+------------+----+---------+----+----------+-----+-----+------------+---------+--------------+-----------+---------------------+--------------------+
|1 |Jose Luis|Angeles|Frias  |null|AEFL740530|Calle|1001   |10     |Queretaro|1796        |2   |XXX      |0   |50        |12345|76000|null        |         |2             |UAQ        |22                   |jose.angeles@xook.mx|
+--+---------+-------+-------+----+----------+-----+-------+-------+---------+------------+----+---------+----+----------+-----+-----+------------+---------+--------------+-----------+---------------------+--------------------+


*/
create table pe_alumno(
	id bigserial primary key,
	nombre varchar,
	paterno varchar,
	materno varchar,
	nacimiento date,
	rfc varchar,
	curp varchar,
	calle varchar,
	num_ext varchar,
	num_int varchar,
	colonia varchar,
	id_municipio bigint references municipio (id),
	sexo bigint,
	imagen bytea,
	matricula varchar constraint uq_matricula unique,
	beca numeric default 0 not null,
	id_cliente bigint references cliente,           -- cliente asociado al alumno, para el caso de alumnos quer requiere facturacion
	clave varchar,
	cp varchar,
	id_pe_alumno bigint references pe_alumno,       -- alumno referenciado o recomendado, para descuentos por referencias
	tel_movil varchar,
	correo varchar
);
