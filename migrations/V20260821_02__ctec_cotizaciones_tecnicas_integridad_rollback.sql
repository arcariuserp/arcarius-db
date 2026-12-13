-- CTEC: rollback de V20260821_02__ctec_cotizaciones_tecnicas_integridad.sql.
-- Conserva tablas, datos y el esquema compartido ventas; elimina las funciones
-- y triggers de integridad CTEC.

begin;

drop trigger if exists trg_ctec_doc_venta_propuesta_tipo_validar
    on doc_venta_propuesta;
drop trigger if exists trg_ctec_doc_venta_propuesta_especificacion_revision
    on doc_venta_detalle_propuesta_especificacion;
drop trigger if exists trg_ctec_doc_venta_propuesta_archivo_revision
    on doc_venta_propuesta_archivo;
drop trigger if exists trg_ctec_doc_venta_propuesta_pago_revision
    on doc_venta_propuesta_condicion_pago;
drop trigger if exists trg_ctec_doc_venta_detalle_propuesta_revision
    on doc_venta_detalle_propuesta;
drop trigger if exists trg_ctec_doc_venta_propuesta_seccion_revision
    on doc_venta_propuesta_seccion;
drop trigger if exists trg_ctec_doc_venta_propuesta_marcar_revision
    on doc_venta_propuesta;
drop trigger if exists trg_ctec_doc_venta_detalle_impuesto_revision
    on doc_venta_detalle_impuesto;
drop trigger if exists trg_ctec_doc_venta_encabezado_update_revision
    on doc_venta_encabezado;
drop trigger if exists trg_ctec_doc_venta_detalle_delete_revision
    on doc_venta_detalle;
drop trigger if exists trg_ctec_doc_venta_detalle_update_revision
    on doc_venta_detalle;
drop trigger if exists trg_ctec_doc_venta_detalle_insert_revision
    on doc_venta_detalle;
drop trigger if exists trg_ctec_doc_venta_propuesta_archivo_inmutable
    on doc_venta_propuesta_archivo;
drop trigger if exists trg_ctec_doc_venta_propuesta_version_envio_inmutable
    on doc_venta_propuesta_version_envio;
drop trigger if exists trg_ctec_doc_venta_propuesta_version_inmutable
    on doc_venta_propuesta_version;
drop trigger if exists trg_ctec_doc_venta_propuesta_version_actualizar
    on doc_venta_propuesta_version;
drop trigger if exists trg_ctec_doc_venta_propuesta_version_validar
    on doc_venta_propuesta_version;
drop trigger if exists trg_ctec_doc_venta_propuesta_archivo_validar
    on doc_venta_propuesta_archivo;
drop trigger if exists trg_ctec_doc_venta_detalle_propuesta_validar
    on doc_venta_detalle_propuesta;

drop function if exists ventas.ctec_doc_venta_propuesta_pago_valido(bigint);
drop function if exists ventas.ctec_doc_venta_propuesta_tipo_validar();
drop function if exists ventas.ctec_doc_venta_propuesta_especificacion_marcar_revision();
drop function if exists ventas.ctec_doc_venta_propuesta_hijo_marcar_revision();
drop function if exists ventas.ctec_doc_venta_propuesta_marcar_revision();
drop function if exists ventas.ctec_doc_venta_detalle_impuesto_marcar_revision();
drop function if exists ventas.ctec_doc_venta_encabezado_marcar_revision();
drop function if exists ventas.ctec_doc_venta_detalle_marcar_revision();
drop function if exists ventas.ctec_doc_venta_propuesta_archivo_inmutable();
drop function if exists ventas.ctec_impedir_mutacion_inmutable();
drop function if exists ventas.ctec_doc_venta_propuesta_version_actualizar();
drop function if exists ventas.ctec_doc_venta_propuesta_version_validar();
drop function if exists ventas.ctec_doc_venta_propuesta_archivo_validar();
drop function if exists ventas.ctec_doc_venta_detalle_propuesta_validar();

commit;
