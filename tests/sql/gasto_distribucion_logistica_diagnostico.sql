-- Diagnostico de SOLO LECTURA. Compatible con psql y editores SQL.
-- Si el test anterior dejo la transaccion abortada, ejecutar ROLLBACK primero.
-- Seleccionar explicitamente registros adecuados en una BASE DE PRUEBAS:
-- el test principal cambia importes temporalmente y dispara triggers existentes.

select current_database() as base_actual, current_user as usuario_actual;

-- Tomar dos valores de id_partida para gasto_id y otro_gasto_id.
-- id_encabezado se muestra solo para reconocer el documento; no usarlo como parametro.
select g.id as id_partida,
       g.id_con_gasto_encabezado as id_encabezado,
       g.concepto,
       g.importe,
       g.id_doc_estatus,
       g.id_fin_moneda
from public.con_gasto_detalle g
where not exists (
    select 1 from public.con_gasto_detalle_log_planifica d
    where d.id_con_gasto_detalle = g.id
)
order by g.id desc
limit 20;

-- Tomar dos valores de id_ot para ot_a y ot_b; el folio puede ser diferente.
select p.id as id_ot, p.folio, p.fecha, p.id_doc_estatus
from public.log_planifica p
order by p.id desc
limit 20;

-- Si falta alguno de los dos pares, crear documentos de prueba mediante los
-- flujos normales de Arcarius. No inventar IDs ni deshabilitar llaves foraneas.
