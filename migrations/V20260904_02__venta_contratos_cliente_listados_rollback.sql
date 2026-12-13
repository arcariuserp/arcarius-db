-- Solo primera instalacion. Si existian funciones, restaurar sus definiciones previas.
begin;
drop function if exists venta.get_cliente_contratos(bigint);
drop function if exists venta.get_cliente_contrato_plantillas();
commit;
