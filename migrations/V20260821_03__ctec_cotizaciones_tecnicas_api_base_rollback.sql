-- CTEC: rollback de V20260821_03__ctec_cotizaciones_tecnicas_api_base.sql.
-- Conserva tablas, datos y el esquema compartido ventas.

begin;

drop function if exists ventas.ctec_doc_venta_propuesta_validar(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_partidas(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_obtener(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_versiones(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_plantillas();

commit;
