alter table crm_proyecto_puesto
    drop constraint if exists fk_crm_proyecto_puesto_fin_moneda;

alter table crm_proyecto_puesto
    drop column if exists id_fin_moneda;
