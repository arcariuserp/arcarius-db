-- Retirar primero la version de API que usa estas funciones.
-- Conserva tabla de asignaciones y datos de V20260908_01. No usar CASCADE.
begin;
set local lock_timeout = '10s';
drop function contabilidad.gasto_ot_eliminar(bigint, bigint, bigint);
drop function contabilidad.gasto_ot_guardar(bigint, bigint, bigint, bigint, numeric, text);
drop function contabilidad.gasto_ot_resumen(bigint, bigint);
drop function contabilidad.gasto_ot_buscar(bigint, bigint, text);
drop function contabilidad.gasto_ot_compatible(bigint, bigint, bigint);
drop function contabilidad.gasto_partida_validar(bigint, bigint, boolean);
drop function contabilidad.gasto_partidas_obtener(bigint, bigint);
drop function contabilidad.gasto_obtener(bigint, bigint);
drop function contabilidad.gasto_acceso(bigint, bigint);
drop function contabilidad.gasto_modo_edicion(bigint);
commit;
