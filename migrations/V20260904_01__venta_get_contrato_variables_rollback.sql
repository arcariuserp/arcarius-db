-- Solo para revertir la primera instalacion de esta funcion.
-- Si ya existia, restaurar su definicion previa en lugar de ejecutar este DROP.
begin;
drop function if exists venta.get_contrato_variables(bigint);
-- Se conserva el schema venta y los datos existentes.
commit;
