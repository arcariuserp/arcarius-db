-- Solo primera instalacion; restaurar definicion previa si la funcion ya existia.
begin;
drop function if exists venta.get_contrato_plantillas_catalogo(bigint);
commit;
