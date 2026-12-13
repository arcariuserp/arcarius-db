begin;
drop function if exists logistica.get_estatus_comercio_exterior_cartaporte(bigint);
drop function if exists logistica.set_comercio_exterior_mercancia(bigint, jsonb);
drop function if exists logistica.get_comercio_exterior_mercancia(bigint);
drop function if exists logistica.set_configuracion_internacional_cartaporte(bigint, jsonb);
drop function if exists logistica.get_configuracion_internacional_cartaporte(bigint);
drop table if exists public.log_planifica_detalle_documentacion_aduanera;
drop table if exists public.log_planifica_detalle_comercio_exterior;
drop table if exists public.log_planifica_regimen_aduanero;
alter table public.log_planifica drop constraint if exists log_planifica_pais_origen_destino_fk;
alter table public.log_planifica drop constraint if exists log_planifica_entrada_salida_merc_chk;
alter table public.log_planifica drop column if exists id_pais_origen_destino;
alter table public.log_planifica drop column if exists entrada_salida_merc;
-- Los catalogos SAT se conservan porque pueden ser compartidos por otros modulos.
commit;
