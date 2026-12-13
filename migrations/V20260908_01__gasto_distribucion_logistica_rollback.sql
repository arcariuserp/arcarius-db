-- Retirar primero el uso de la relacion en API/Angular.
-- Reversion conservadora: no elimina asignaciones existentes.
begin;
set local lock_timeout = '10s';
lock table public.con_gasto_detalle_log_planifica in access exclusive mode;

do $rollback$
begin
    if exists (select 1 from public.con_gasto_detalle_log_planifica) then
        raise exception 'Hay distribuciones de gastos. Conservarlas y resolver su retiro antes de revertir esta migracion.';
    end if;
end;
$rollback$;

drop trigger trg_gasto_importe_distribucion_logistica_validar on public.con_gasto_detalle;
drop trigger trg_gasto_distribucion_logistica_validar on public.con_gasto_detalle_log_planifica;
drop function public.gasto_importe_distribucion_logistica_validar();
drop function public.gasto_distribucion_logistica_validar();
drop table public.con_gasto_detalle_log_planifica;
commit;
