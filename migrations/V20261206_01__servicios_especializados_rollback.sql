-- Revierte el módulo solo si no tiene expedientes. Nunca borra contratos ni datos operativos.
begin;
do $$
begin
    if exists (select 1 from rrhh.repse_expediente) then
        raise exception 'Conserve o migre los expedientes REPSE antes de revertir.';
    end if;
end;
$$;
drop function rrhh.repse_reporte(bigint,bigint,date,date);
drop function rrhh.repse_guardar(bigint,text,bigint,jsonb);
drop function rrhh.repse_contrato_html(bigint,bigint);
drop function rrhh.repse_consultar(bigint,text,bigint,bigint,text);
drop table rrhh.repse_bitacora, rrhh.repse_servicio, rrhh.repse_asignacion,
    rrhh.repse_centro, rrhh.repse_cotizacion, rrhh.repse_expediente, rrhh.repse_acceso;
commit;
