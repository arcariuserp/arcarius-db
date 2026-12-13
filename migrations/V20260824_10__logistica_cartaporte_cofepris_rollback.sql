begin;

drop function if exists logistica.get_estatus_cofepris_cartaporte(bigint);
drop function if exists logistica.set_cofepris_cartaporte(bigint, jsonb);
drop function if exists logistica.get_cofepris_cartaporte(bigint);
drop table if exists public.log_planifica_detalle_cofepris;

commit;

