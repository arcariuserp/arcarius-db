begin;

drop function if exists activo.con_activo_extintor_hallazgo_resolver(bigint, text, text, integer, bigint);
drop function if exists activo.con_activo_extintor_hallazgo_guardar(jsonb, bigint);
drop function if exists activo.con_activo_extintor_hallazgos(bigint, boolean);
drop function if exists activo.con_activo_extintor_inspeccion_guardar(jsonb, bigint);
drop function if exists activo.con_activo_extintor_inspeccion_carga(bigint, text, date);
drop function if exists activo.con_activo_extintor_checklist_aplica(jsonb, bigint);

alter table con_activo_extintor_hallazgo drop constraint if exists ck_ext_hall_version;
alter table con_activo_extintor_hallazgo drop column if exists version;

commit;
