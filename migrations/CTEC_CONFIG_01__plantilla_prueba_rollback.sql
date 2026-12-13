-- CTEC rollback no destructivo de la plantilla de prueba.
-- No elimina secciones ni deshabilita tipos de documento que puedan estar en uso.

begin;

update public.doc_venta_propuesta_plantilla
   set activo = false,
       fecha_modificacion = current_timestamp
 where codigo = 'CTEC_PRUEBA';

commit;
