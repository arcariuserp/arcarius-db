-- Revertir primero Angular/API. No ejecutar mientras se usen las pestañas nuevas.
-- No borra datos, tablas ni las cuatro funciones desktop.
-- La correccion del conteo de recepciones canceladas se conserva intencionalmente.
begin;
drop function if exists compra.get_seguimiento_compra_productos_web(bigint, varchar, boolean);
drop function if exists compra.get_seguimiento_compra_detalle_web(bigint, bigint, boolean);
drop function if exists compra.get_seguimiento_compra_documentos_web(bigint, varchar, boolean);
commit;
