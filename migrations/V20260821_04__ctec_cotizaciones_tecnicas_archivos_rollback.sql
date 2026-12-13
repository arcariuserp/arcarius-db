-- CTEC rollback: consulta de archivos de propuesta tecnica.

begin;

drop function if exists ventas.ctec_doc_venta_propuesta_archivos(bigint);

commit;
