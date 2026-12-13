begin;

drop function if exists logistica.importar_activos_cartaporte(bigint, jsonb);
drop function if exists logistica.importar_documento_venta_cartaporte(bigint, bigint);
drop function if exists logistica.previsualizar_documento_venta_cartaporte(bigint);
drop function if exists logistica.buscar_documentos_venta_cartaporte(text, integer);
drop function if exists logistica.buscar_activos_cartaporte(text, integer);

drop index if exists public.ux_log_planifica_detalle_venta_origen;
drop index if exists public.ix_log_planifica_detalle_activo_origen;

alter table public.log_planifica_detalle
    drop constraint if exists log_planifica_detalle_doc_venta_detalle_fk;

alter table public.log_planifica_detalle
    drop column if exists id_doc_venta_detalle;

commit;
