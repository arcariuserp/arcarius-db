-- Retirar primero la version API/Angular que utiliza estas funciones.
-- No elimina partidas, impuestos ni XML importados.
begin;
set local lock_timeout = '10s';
drop function contabilidad.gasto_xml_guardar(bigint, bigint, bigint, bigint, bigint, boolean, jsonb, bytea, text);
drop function contabilidad.gasto_xml_preparar(bigint, bigint, jsonb);
drop function contabilidad.gasto_permiso_modificar(bigint);
commit;
