-- Revertir primero API y Angular. No usar CASCADE ni borrar datos/documentos generados.
begin;
drop function if exists compra.procesa_requisicion_seguimiento_web(bigint, varchar, bigint, bigint, varchar, boolean);
drop function if exists compra.get_requisicion_seguimiento_destinos_web(bigint, varchar, bigint);
drop function if exists compra.get_requisicion_seguimiento_productos_web(bigint, varchar);
drop function if exists compra.get_requisicion_seguimiento_detalle_web(bigint, varchar, boolean);
drop function if exists compra.get_requisicion_seguimiento_documentos_web(bigint, varchar, boolean);
-- Conservar la correccion de cancelaciones; no reintroducir el error del cursor.
commit;
