-- Rollback de V20260806_01__modulo_extintores.sql
-- ADVERTENCIA: elimina permanentemente todo el historial y configuracion del modulo de extintores.
-- Ejecutar solamente si la migracion debe revertirse y despues de respaldar la informacion.

begin;

drop trigger if exists trg_ext_insp_proteger_cierre on con_activo_extintor_inspeccion;
drop trigger if exists trg_ext_serv_proteger_cierre on con_activo_extintor_servicio;
drop trigger if exists trg_ext_inspd_proteger on con_activo_extintor_inspeccion_detalle;
drop trigger if exists trg_ext_chk_proteger on con_activo_extintor_checklist;
drop trigger if exists trg_ext_chkd_proteger on con_activo_extintor_checklist_detalle;

drop function if exists activo.con_activo_extintor_proteger_checklist();
drop function if exists activo.con_activo_extintor_proteger_detalle();
drop function if exists activo.con_activo_extintor_proteger_cierre();
drop function if exists activo.con_activo_extintor_reporte_mensual(integer, integer, bigint);
drop function if exists activo.con_activo_extintor_historial(bigint, integer);
drop function if exists activo.con_activo_extintor_inspecciones_pendientes(date, bigint);
drop function if exists activo.con_activo_extintor_dashboard();
drop function if exists activo.con_activo_extintor_listado(text, bigint, bigint, boolean, integer, integer);
drop function if exists activo.con_activo_extintor_identificar(uuid);
drop function if exists activo.con_activo_extintor_carga(bigint);
drop function if exists activo.con_activo_extintor_proveedores(text, integer);
drop function if exists activo.con_activo_extintor_catalogos();
drop function if exists activo.con_activo_extintor_vencimientos(bigint);

drop table if exists con_activo_extintor_movimiento;
drop table if exists con_activo_extintor_eventualidad;
drop table if exists con_activo_extintor_servicio;
drop table if exists con_activo_extintor_hallazgo;
drop table if exists con_activo_extintor_inspeccion_detalle;
drop table if exists con_activo_extintor_inspeccion;
drop table if exists con_activo_extintor_checklist_detalle;
drop table if exists con_activo_extintor_checklist;
drop table if exists con_activo_extintor_inspeccion_opcion;
drop table if exists con_activo_extintor_configuracion;
drop table if exists con_activo_extintor_regla;
drop table if exists con_activo_extintor_ubicacion_historial;
drop table if exists con_activo_extintor_clase;
drop table if exists con_activo_extintor;
drop table if exists con_activo_extintor_ubicacion;
drop table if exists con_activo_extintor_estatus;
drop table if exists con_activo_extintor_clase_fuego;
drop table if exists con_activo_extintor_agente;

-- No se elimina el schema activo porque es compartido por otros modulos.

commit;
