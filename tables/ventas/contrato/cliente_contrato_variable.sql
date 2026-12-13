/*
    catalogo de variables para los contratos de los clientes

    [
  {
    "id": 1,
    "descripcion": "${ContratoFechaInicial}",
    "dato": "select extract(day from fecha_inicia) || ' de ' || (select descripcion from periodo where id = extract(month from fecha_inicia)) || ' de ' || extract(year from fecha_inicia) from\r\n(select fecha_inicia from clb_membresia_contrato where id = @id_contrato) as tempo"
  },
  {
    "id": 2,
    "descripcion": "${ContratoFechaFinal}",
    "dato": "select extract(day from fecha_termina) || ' de ' || (select descripcion from periodo where id = extract(month from fecha_termina)) || ' de ' || extract(year from fecha_termina) from\r\n(select fecha_termina from clb_membresia_contrato where id = @id_contrato) as tempo"
  },
  {
    "id": 3,
    "descripcion": "${ContratoFecha}",
    "dato": "select extract(day from fecha) || ' de ' || (select descripcion from periodo where id = extract(month from fecha)) || ' de ' || extract(year from fecha) from\r\n(select fecha from clb_membresia_contrato where id = @id_contrato) as tempo"
  },
  {
    "id": 4,
    "descripcion": "${MebresiaDomicilio}",
    "dato": "select calle || ' ' || num_ext || ' ' || num_int || ' ' || colonia || ' ' || cp || ' ' || municipio.descripcion || ', ' || estado.descripcion \r\nfrom clb_membresia \r\n\tinner join municipio on municipio.id = clb_membresia.id_municipio \r\n\tinner join estado on estado.id = municipio.id_estado where clb_membresia.id = @id_clb_membresia"
  }
]
*/

create table cliente_contrato_variable(
	id bigserial primary key,
	descripcion varchar,
	dato text
);
