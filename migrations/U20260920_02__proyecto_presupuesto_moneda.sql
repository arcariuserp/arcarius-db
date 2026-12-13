/* Moneda del presupuesto por clasificador del proyecto. */
alter table crm_proyecto_presupuesto
    add column if not exists id_fin_moneda bigint;

update crm_proyecto_presupuesto
set id_fin_moneda = 101
where id_fin_moneda is null;

alter table crm_proyecto_presupuesto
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
        where c.conrelid = 'crm_proyecto_presupuesto'::regclass
          and c.contype = 'f'
          and a.attname = 'id_fin_moneda'
    ) then
        alter table crm_proyecto_presupuesto
            add constraint fk_crm_proyecto_presupuesto_fin_moneda
            foreign key (id_fin_moneda) references fin_moneda;
    end if;
end $$;
