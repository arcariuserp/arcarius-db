alter table crm_proyecto_presupuesto
    drop constraint if exists fk_crm_proyecto_presupuesto_fin_moneda;

alter table crm_proyecto_presupuesto
    drop column if exists id_fin_moneda;
