-- =================================================================================================
-- Arcarius ERP - Extintores
-- Reinspecciones de seguimiento dentro de un mismo periodo.
-- Requiere: V20260824_05__extintores_inspeccion_cierre_hotfix.sql.
--
-- La inspeccion mensual permanece unica por extintor y periodo. Las verificaciones
-- posteriores se registran como REINSPECCION y conservan su propia evidencia.
-- =================================================================================================

begin;

alter table con_activo_extintor_inspeccion
    add column if not exists id_con_activo_extintor_inspeccion_origen bigint;

do $migration$
begin
    if not exists (
        select 1
          from pg_constraint
         where conrelid = 'con_activo_extintor_inspeccion'::regclass
           and conname = 'fk_ext_insp_origen'
    ) then
        alter table con_activo_extintor_inspeccion
            add constraint fk_ext_insp_origen
            foreign key (id_con_activo_extintor_inspeccion_origen)
            references con_activo_extintor_inspeccion(id)
            on delete restrict;
    end if;

    if not exists (
        select 1
          from pg_constraint
         where conrelid = 'con_activo_extintor_inspeccion'::regclass
           and conname = 'ck_ext_insp_origen'
    ) then
        alter table con_activo_extintor_inspeccion
            add constraint ck_ext_insp_origen check (
                (tipo = 'REINSPECCION' and id_con_activo_extintor_inspeccion_origen is not null)
                or (tipo <> 'REINSPECCION' and id_con_activo_extintor_inspeccion_origen is null)
            ) not valid;
    end if;

    if not exists (
        select 1
          from pg_constraint
         where conrelid = 'con_activo_extintor_inspeccion'::regclass
           and conname = 'ck_ext_insp_origen_distinto'
    ) then
        alter table con_activo_extintor_inspeccion
            add constraint ck_ext_insp_origen_distinto check (
                id_con_activo_extintor_inspeccion_origen is null
                or id_con_activo_extintor_inspeccion_origen <> id
            );
    end if;

    -- Los registros nuevos siempre quedan protegidos. La validacion completa se realiza
    -- si no existen reinspecciones heredadas sin una mensual que permita vincularlas.
    if not exists (
        select 1
          from con_activo_extintor_inspeccion
         where (tipo = 'REINSPECCION' and id_con_activo_extintor_inspeccion_origen is null)
            or (tipo <> 'REINSPECCION' and id_con_activo_extintor_inspeccion_origen is not null)
    ) then
        alter table con_activo_extintor_inspeccion
            validate constraint ck_ext_insp_origen;
    end if;
end;
$migration$;

create index if not exists ix_ext_insp_origen
    on con_activo_extintor_inspeccion(id_con_activo_extintor_inspeccion_origen)
    where id_con_activo_extintor_inspeccion_origen is not null;

-- Vincula automaticamente la reinspeccion con la inspeccion mensual cerrada del periodo.
-- El vinculo se determina en la base para que tambien aplique a integraciones distintas de Angular.
create or replace function activo.con_activo_extintor_vincular_reinspeccion()
returns trigger
language plpgsql
volatile
security invoker
set search_path = public, activo, pg_temp
as $function$
declare
    v_origen con_activo_extintor_inspeccion%rowtype;
begin
    if new.tipo <> 'REINSPECCION' then
        new.id_con_activo_extintor_inspeccion_origen := null;
        return new;
    end if;

    if new.id_con_activo_extintor_inspeccion_origen is null then
        select inspeccion.*
          into v_origen
          from con_activo_extintor_inspeccion inspeccion
         where inspeccion.id_con_activo_extintor = new.id_con_activo_extintor
           and inspeccion.tipo = 'MENSUAL'
           and inspeccion.periodo = new.periodo
           and inspeccion.estatus = 'CERRADA'
         order by inspeccion.fecha_cierre desc, inspeccion.id desc
         limit 1;

        if not found then
            raise exception 'No existe una inspeccion mensual cerrada para vincular la reinspeccion de este periodo.';
        end if;

        new.id_con_activo_extintor_inspeccion_origen := v_origen.id;
        return new;
    end if;

    select inspeccion.*
      into v_origen
      from con_activo_extintor_inspeccion inspeccion
     where inspeccion.id = new.id_con_activo_extintor_inspeccion_origen;

    if not found
       or v_origen.id_con_activo_extintor <> new.id_con_activo_extintor
       or v_origen.tipo <> 'MENSUAL'
       or v_origen.periodo <> new.periodo
       or v_origen.estatus <> 'CERRADA' then
        raise exception 'La inspeccion de origen no es una inspeccion mensual cerrada del mismo extintor y periodo.';
    end if;

    return new;
end;
$function$;

comment on function activo.con_activo_extintor_vincular_reinspeccion() is
    'Vincula cada reinspeccion con la inspeccion mensual cerrada del mismo extintor y periodo.';

drop trigger if exists trg_ext_insp_vincular_reinspeccion on con_activo_extintor_inspeccion;
create trigger trg_ext_insp_vincular_reinspeccion
before insert on con_activo_extintor_inspeccion
for each row execute function activo.con_activo_extintor_vincular_reinspeccion();

comment on column con_activo_extintor_inspeccion.id_con_activo_extintor_inspeccion_origen is
    'Inspeccion mensual cerrada que origino la reinspeccion de seguimiento.';

commit;
