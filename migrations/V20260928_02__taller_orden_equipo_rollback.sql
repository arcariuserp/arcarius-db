drop index if exists public.ix_doc_venta_encabezado_taller_equipo;

alter table public.doc_venta_encabezado
    drop constraint if exists fk_doc_venta_encabezado_tal_equipo;

alter table public.doc_venta_encabezado
    drop column if exists id_tal_equipo;
