/*
Relaciona los archivos del expediente directamente con el empleado y el
componente del checklist. Se conserva la columna anterior temporalmente para
no perder referencias históricas durante la transición.
*/

alter table rh_checklist_archivo
    add column if not exists id_rh_empleado bigint,
    add column if not exists id_rh_checklist_componente bigint;

/*
   La actualización se ejecuta dinámicamente porque una base nueva puede ya
   tener el modelo directo y no contar con la columna histórica.
*/
do $$
begin
    if to_regclass('rh_checklist_empleado') is not null
       and exists (
           select 1
           from information_schema.columns
           where table_schema = current_schema()
             and table_name = 'rh_checklist_archivo'
             and column_name = 'id_rh_checklist_empleado'
       ) then
        execute '
            update rh_checklist_archivo archivo
               set id_rh_empleado = empleado.id_rh_empleado,
                   id_rh_checklist_componente = empleado.id_rh_checklist_componente
              from rh_checklist_empleado empleado
             where empleado.id = archivo.id_rh_checklist_empleado
               and archivo.id_rh_empleado is null';
    end if;
end $$;

do $$
begin
    if not exists (
        select 1 from pg_constraint
         where conname = 'fk_rh_checklist_archivo_empleado'
    ) then
        alter table rh_checklist_archivo
            add constraint fk_rh_checklist_archivo_empleado
            foreign key (id_rh_empleado) references rh_empleado (id);
    end if;

    if not exists (
        select 1 from pg_constraint
         where conname = 'fk_rh_checklist_archivo_componente'
    ) then
        alter table rh_checklist_archivo
            add constraint fk_rh_checklist_archivo_componente
            foreign key (id_rh_checklist_componente) references rh_checklist_componente (id);
    end if;
end $$;

alter table rh_checklist_archivo
    alter column id_rh_empleado set not null,
    alter column id_rh_checklist_componente set not null;

do $$
begin
    if exists (
        select 1
        from information_schema.columns
        where table_schema = current_schema()
          and table_name = 'rh_checklist_archivo'
          and column_name = 'id_rh_checklist_empleado'
    ) then
        alter table rh_checklist_archivo
            alter column id_rh_checklist_empleado drop not null;
    end if;
end $$;
