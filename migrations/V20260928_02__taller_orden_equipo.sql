/*
    Relaciona una orden de servicio de taller con el equipo atendido.

    La columna es nullable porque doc_venta_encabezado es compartida por
    distintos tipos de documentos. Para las ordenes de servicio (1102) se
    utiliza para distinguir cada compromiso de equipo proveniente de una
    cotizacion.
*/

alter table public.doc_venta_encabezado
    add column if not exists id_tal_equipo bigint;

do $$
begin
    if not exists (
        select 1
        from pg_constraint
        where conname = 'fk_doc_venta_encabezado_tal_equipo'
          and conrelid = 'public.doc_venta_encabezado'::regclass
    ) then
        alter table public.doc_venta_encabezado
            add constraint fk_doc_venta_encabezado_tal_equipo
            foreign key (id_tal_equipo)
            references public.tal_equipo(id);
    end if;
end;
$$;

create index if not exists ix_doc_venta_encabezado_taller_equipo
    on public.doc_venta_encabezado (id_doc_tipo, id_tal_equipo);

comment on column public.doc_venta_encabezado.id_tal_equipo is
    'Equipo atendido por una orden de servicio de taller; aplica principalmente al tipo de documento 1102.';
