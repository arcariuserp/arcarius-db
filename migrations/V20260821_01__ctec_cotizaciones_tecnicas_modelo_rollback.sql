-- CTEC: rollback de V20260821_01__ctec_cotizaciones_tecnicas_modelo.sql.
-- Requiere revertir antes V20260821_02__ctec_cotizaciones_tecnicas_integridad.sql.
-- ADVERTENCIA: elimina definitivamente los datos CTEC almacenados.

begin;

drop table if exists public.doc_venta_propuesta_version_envio;
drop table if exists public.doc_venta_propuesta_archivo;
drop table if exists public.doc_venta_propuesta_version;
drop table if exists public.doc_venta_propuesta_condicion_pago;
drop table if exists public.doc_venta_detalle_propuesta_especificacion;
drop table if exists public.doc_venta_detalle_propuesta;
drop table if exists public.doc_venta_propuesta_seccion;
drop table if exists public.doc_venta_propuesta;
drop table if exists public.doc_venta_propuesta_doc_tipo;
drop table if exists public.doc_venta_propuesta_plantilla_seccion;
drop table if exists public.doc_venta_propuesta_plantilla;

commit;
