/* Moneda del costo por hora configurado para cada puesto del proyecto. */
alter table crm_proyecto_puesto
    add column if not exists id_fin_moneda bigint default 101;

update crm_proyecto_puesto
set id_fin_moneda = 101
where id_fin_moneda is null;

alter table crm_proyecto_puesto
    alter column id_fin_moneda set default 101,
    alter column id_fin_moneda set not null;

do $$
begin
    if not exists (
        select 1
        from pg_constraint c
            inner join pg_attribute a
                on a.attrelid = c.conrelid
               and a.attnum = any(c.conkey)
        where c.conrelid = 'crm_proyecto_puesto'::regclass
          and c.contype = 'f'
          and a.attname = 'id_fin_moneda'
    ) then
        alter table crm_proyecto_puesto
            add constraint fk_crm_proyecto_puesto_fin_moneda
            foreign key (id_fin_moneda) references fin_moneda;
    end if;
end $$;
