-- CTEC rollback: snapshot y validacion integral de emision.
-- Identificador del desarrollo: CTEC.

begin;

drop function if exists ventas.ctec_doc_venta_propuesta_snapshot(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_emitir_validar(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_reporte_configuracion(bigint);

commit;
