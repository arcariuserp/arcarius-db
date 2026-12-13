begin;

-- Los catalogos sat_regimen_aduanero, sat_tipo_materia y
-- sat_documento_aduanero ya existen y son compartidos por otros modulos.

alter table public.log_planifica
    add column if not exists entrada_salida_merc varchar(7),
    add column if not exists id_pais_origen_destino bigint;

do $$
begin
    if not exists (select 1 from pg_constraint where conname = 'log_planifica_entrada_salida_merc_chk') then
        alter table public.log_planifica add constraint log_planifica_entrada_salida_merc_chk
            check (entrada_salida_merc is null or entrada_salida_merc in ('Entrada', 'Salida'));
    end if;
    if not exists (select 1 from pg_constraint where conname = 'log_planifica_pais_origen_destino_fk') then
        alter table public.log_planifica add constraint log_planifica_pais_origen_destino_fk
            foreign key (id_pais_origen_destino) references public.pais(id);
    end if;
end;
$$;

create table if not exists public.log_planifica_regimen_aduanero (
    id bigserial primary key,
    id_log_planifica bigint not null references public.log_planifica(id) on delete cascade,
    id_sat_regimenaduanero bigint not null references public.sat_regimen_aduanero(id),
    unique (id_log_planifica, id_sat_regimenaduanero)
);

create table if not exists public.log_planifica_detalle_comercio_exterior (
    id bigserial primary key,
    id_log_planifica_detalle bigint not null references public.log_planifica_detalle(id) on delete cascade,
    id_sat_tipomateria bigint not null references public.sat_tipo_materia(id),
    descripcion_materia varchar(50),
    unique (id_log_planifica_detalle),
    check (descripcion_materia is null or descripcion_materia not like '%|%')
);

create table if not exists public.log_planifica_detalle_documentacion_aduanera (
    id bigserial primary key,
    id_log_planifica_detalle bigint not null references public.log_planifica_detalle(id) on delete cascade,
    id_sat_documentoaduanero bigint not null references public.sat_documento_aduanero(id),
    num_pedimento varchar(21),
    ident_doc_aduanero varchar(150),
    rfc_impo varchar(13),
    check (ident_doc_aduanero is null or ident_doc_aduanero not like '%|%')
);

create index if not exists ix_log_planifica_regimen_aduanero_plan
    on public.log_planifica_regimen_aduanero(id_log_planifica);
create index if not exists ix_log_planifica_documentacion_detalle
    on public.log_planifica_detalle_documentacion_aduanera(id_log_planifica_detalle);

comment on table public.log_planifica_regimen_aduanero is 'Regimenes aduaneros del nodo RegimenesAduaneros Carta Porte 3.1.';
comment on table public.log_planifica_detalle_comercio_exterior is 'Tipo y descripcion de materia por mercancia internacional.';
comment on table public.log_planifica_detalle_documentacion_aduanera is 'Documentacion aduanera por mercancia internacional.';

create or replace function logistica.get_configuracion_internacional_cartaporte(p_id_log_planifica bigint)
returns json language sql stable as $$
    select json_build_object(
        'configuracion', json_build_object(
            'id_log_planifica', planifica.id,
            'internacional', coalesce(planifica.internacional, false),
            'entrada_salida_merc', coalesce(planifica.entrada_salida_merc, ''),
            'id_pais_origen_destino', coalesce(planifica.id_pais_origen_destino, -1),
            'id_sat_cvetransporte', coalesce(planifica.id_sat_cvetransporte, 1),
            'regimenes_aduaneros', coalesce((
                select json_agg(relacion.id_sat_regimenaduanero order by relacion.id)
                  from public.log_planifica_regimen_aduanero relacion
                  join public.sat_regimen_aduanero regimen on regimen.id = relacion.id_sat_regimenaduanero
                   and current_date between regimen.inicial and coalesce(regimen.final, current_date)
                 where relacion.id_log_planifica = planifica.id
            ), '[]'::json)
        ),
        'catalogos', json_build_object(
            'paises', coalesce((select json_agg(row_to_json(p) order by p.descripcion)
                from (select id, c_pais as codigo, descripcion from public.pais where c_pais is not null) p), '[]'::json),
            'vias', coalesce((select json_agg(row_to_json(v) order by v.codigo)
                from (select id, codigo, descripcion from public.sat_cvetransporte) v), '[]'::json),
            'regimenes', coalesce((select json_agg(row_to_json(r) order by r.codigo)
                from (select id, codigo, descripcion, impo_expo as impoexpo
                        from public.sat_regimen_aduanero
                       where current_date between inicial and coalesce(final, current_date)) r), '[]'::json)
        )
    )
      from public.log_planifica planifica
     where planifica.id = p_id_log_planifica;
$$;

create or replace function logistica.set_configuracion_internacional_cartaporte(
    p_id_log_planifica bigint,
    p_datos jsonb
)
returns json language plpgsql as $$
declare
    v_internacional boolean := coalesce((p_datos ->> 'internacional')::boolean, false);
    v_entrada_salida varchar := nullif(trim(p_datos ->> 'entrada_salida_merc'), '');
    v_id_pais bigint := nullif(p_datos ->> 'id_pais_origen_destino', '')::bigint;
    v_id_via bigint := nullif(p_datos ->> 'id_sat_cvetransporte', '')::bigint;
    v_regimenes jsonb := coalesce(p_datos -> 'regimenes_aduaneros', '[]'::jsonb);
    v_invalidos integer;
begin
    perform 1 from public.log_planifica where id = p_id_log_planifica for update;
    if not found then raise exception 'La Carta Porte % no existe.', p_id_log_planifica; end if;

    if not v_internacional then
        update public.log_planifica set internacional = false, entrada_salida_merc = null,
               id_pais_origen_destino = null where id = p_id_log_planifica;
        delete from public.log_planifica_regimen_aduanero where id_log_planifica = p_id_log_planifica;
        return json_build_object('id_log_planifica', p_id_log_planifica, 'internacional', false);
    end if;

    if v_entrada_salida not in ('Entrada', 'Salida') then raise exception 'Seleccione Entrada o Salida.'; end if;
    if not exists (select 1 from public.pais where id = v_id_pais and c_pais is not null) then
        raise exception 'Seleccione un pais de origen o destino valido.';
    end if;
    if not exists (select 1 from public.sat_cvetransporte where id = v_id_via) then
        raise exception 'Seleccione una via de entrada o salida valida.';
    end if;
    if jsonb_typeof(v_regimenes) <> 'array' or jsonb_array_length(v_regimenes) = 0 then
        raise exception 'Seleccione al menos un regimen aduanero.';
    end if;

    select count(*) into v_invalidos
      from jsonb_array_elements_text(v_regimenes) elemento
      left join public.sat_regimen_aduanero regimen on regimen.id = elemento::bigint
       and current_date between regimen.inicial and coalesce(regimen.final, current_date)
     where regimen.id is null or position(v_entrada_salida in regimen.impo_expo) = 0;
    if v_invalidos > 0 then raise exception 'Existen regimenes aduaneros no validos para %.', v_entrada_salida; end if;

    update public.log_planifica set internacional = true, entrada_salida_merc = v_entrada_salida,
           id_pais_origen_destino = v_id_pais, id_sat_cvetransporte = v_id_via
     where id = p_id_log_planifica;
    delete from public.log_planifica_regimen_aduanero where id_log_planifica = p_id_log_planifica;
    insert into public.log_planifica_regimen_aduanero (id_log_planifica, id_sat_regimenaduanero)
    select p_id_log_planifica, elemento::bigint from jsonb_array_elements_text(v_regimenes) elemento
    group by elemento;

    return json_build_object('id_log_planifica', p_id_log_planifica, 'internacional', true,
        'entrada_salida_merc', v_entrada_salida);
end;
$$;

create or replace function logistica.get_comercio_exterior_mercancia(p_id_log_planifica_detalle bigint)
returns json language sql stable as $$
    select json_build_object(
        'detalle', json_build_object(
            'id_log_planifica_detalle', detalle.id,
            'entrada_salida_merc', coalesce(planifica.entrada_salida_merc, ''),
            'id_sat_tipomateria', coalesce(exterior.id_sat_tipomateria, -1),
            'descripcion_materia', coalesce(exterior.descripcion_materia, ''),
            'documentacion_aduanera', coalesce((select json_agg(row_to_json(d) order by d.id)
                from (select documento.id, documento.id_sat_documentoaduanero,
                             coalesce(documento.num_pedimento, '') as num_pedimento,
                             coalesce(documento.ident_doc_aduanero, '') as ident_doc_aduanero,
                             coalesce(documento.rfc_impo, '') as rfc_impo
                        from public.log_planifica_detalle_documentacion_aduanera documento
                       where documento.id_log_planifica_detalle = detalle.id) d), '[]'::json)
        ),
        'catalogos', json_build_object(
            'tipos_materia', coalesce((select json_agg(row_to_json(t) order by t.codigo)
                from (select id, codigo, descripcion from public.sat_tipo_materia
                       where current_date between inicial and coalesce(final, current_date)) t), '[]'::json),
            'documentos', coalesce((select json_agg(row_to_json(d) order by d.codigo)
                from (select id, codigo, descripcion from public.sat_documento_aduanero
                       where current_date between inicial and coalesce(final, current_date)) d), '[]'::json)
        )
    )
      from public.log_planifica_detalle detalle
      join public.log_planifica planifica on planifica.id = detalle.id_log_planifica
      left join public.log_planifica_detalle_comercio_exterior exterior
        on exterior.id_log_planifica_detalle = detalle.id
     where detalle.id = p_id_log_planifica_detalle;
$$;

create or replace function logistica.set_comercio_exterior_mercancia(
    p_id_log_planifica_detalle bigint,
    p_datos jsonb
)
returns json language plpgsql as $$
declare
    v_entrada_salida varchar;
    v_id_tipo bigint := nullif(p_datos ->> 'id_sat_tipomateria', '')::bigint;
    v_descripcion varchar := nullif(trim(p_datos ->> 'descripcion_materia'), '');
    v_documentos jsonb := coalesce(p_datos -> 'documentacion_aduanera', '[]'::jsonb);
    v_invalidos integer;
begin
    select planifica.entrada_salida_merc into v_entrada_salida
      from public.log_planifica_detalle detalle
      join public.log_planifica planifica on planifica.id = detalle.id_log_planifica
     where detalle.id = p_id_log_planifica_detalle and coalesce(planifica.internacional, false)
     for update of detalle;
    if not found then raise exception 'La mercancia no pertenece a una Carta Porte internacional.'; end if;
    if not exists (select 1 from public.sat_tipo_materia where id = v_id_tipo
                    and current_date between inicial and coalesce(final, current_date)) then
        raise exception 'Seleccione el tipo de materia.';
    end if;
    if (select codigo from public.sat_tipo_materia where id = v_id_tipo) = '05' and v_descripcion is null then
        raise exception 'Capture la descripcion de la materia.';
    end if;
    if jsonb_typeof(v_documentos) <> 'array' then raise exception 'La documentacion aduanera no es valida.'; end if;
    if v_entrada_salida = 'Entrada' and jsonb_array_length(v_documentos) = 0 then
        raise exception 'La entrada de mercancias requiere documentacion aduanera.';
    end if;

    select count(*) into v_invalidos
      from jsonb_array_elements(v_documentos) elemento
      left join public.sat_documento_aduanero tipo on tipo.id = nullif(elemento ->> 'id_sat_documentoaduanero', '')::bigint
       and current_date between tipo.inicial and coalesce(tipo.final, current_date)
     where tipo.id is null
        or (v_entrada_salida = 'Salida' and tipo.codigo = '01')
        or (tipo.codigo = '01' and coalesce(elemento ->> 'num_pedimento', '') !~ '^[0-9]{2}  [0-9]{2}  [0-9]{4}  [0-9]{7}$')
        or (tipo.codigo = '01' and coalesce(elemento ->> 'rfc_impo', '') !~ '^[A-ZÑ&]{3,4}[0-9]{6}[A-Z0-9]{3}$')
        or (tipo.codigo <> '01' and nullif(trim(elemento ->> 'ident_doc_aduanero'), '') is null);
    if v_invalidos > 0 then raise exception 'Existen documentos aduaneros incompletos o incompatibles con %.', v_entrada_salida; end if;

    insert into public.log_planifica_detalle_comercio_exterior
        (id_log_planifica_detalle, id_sat_tipomateria, descripcion_materia)
    values (p_id_log_planifica_detalle, v_id_tipo,
            case when (select codigo from public.sat_tipo_materia where id = v_id_tipo) = '05' then v_descripcion end)
    on conflict (id_log_planifica_detalle) do update set
        id_sat_tipomateria = excluded.id_sat_tipomateria,
        descripcion_materia = excluded.descripcion_materia;

    delete from public.log_planifica_detalle_documentacion_aduanera
     where id_log_planifica_detalle = p_id_log_planifica_detalle;
    insert into public.log_planifica_detalle_documentacion_aduanera
        (id_log_planifica_detalle, id_sat_documentoaduanero, num_pedimento, ident_doc_aduanero, rfc_impo)
    select p_id_log_planifica_detalle,
           (elemento ->> 'id_sat_documentoaduanero')::bigint,
           case when tipo.codigo = '01' then nullif(elemento ->> 'num_pedimento', '') end,
           case when tipo.codigo <> '01' then nullif(trim(elemento ->> 'ident_doc_aduanero'), '') end,
           case when tipo.codigo = '01' then upper(nullif(trim(elemento ->> 'rfc_impo'), '')) end
      from jsonb_array_elements(v_documentos) elemento
      join public.sat_documento_aduanero tipo on tipo.id = (elemento ->> 'id_sat_documentoaduanero')::bigint
       and current_date between tipo.inicial and coalesce(tipo.final, current_date);

    return json_build_object('id_log_planifica_detalle', p_id_log_planifica_detalle, 'guardado', true);
end;
$$;

create or replace function logistica.get_estatus_comercio_exterior_cartaporte(p_id_log_planifica bigint)
returns json language sql stable as $$
    select coalesce(json_agg(row_to_json(d) order by d.id_log_planifica_detalle), '[]'::json)
      from (select detalle.id as id_log_planifica_detalle,
                   exterior.id is not null and tipo.id is not null as configurado,
                   coalesce(tipo.codigo, '') as tipo_materia
              from public.log_planifica_detalle detalle
              left join public.log_planifica_detalle_comercio_exterior exterior on exterior.id_log_planifica_detalle = detalle.id
              left join public.sat_tipo_materia tipo on tipo.id = exterior.id_sat_tipomateria
               and current_date between tipo.inicial and coalesce(tipo.final, current_date)
             where detalle.id_log_planifica = p_id_log_planifica) d;
$$;

comment on function logistica.get_configuracion_internacional_cartaporte(bigint) is 'Obtiene configuracion y catalogos de comercio exterior de una Carta Porte.';
comment on function logistica.set_configuracion_internacional_cartaporte(bigint, jsonb) is 'Valida y guarda sentido, pais, via y regimenes aduaneros.';
comment on function logistica.get_comercio_exterior_mercancia(bigint) is 'Obtiene tipo de materia y documentos aduaneros de una mercancia.';
comment on function logistica.set_comercio_exterior_mercancia(bigint, jsonb) is 'Valida y guarda tipo de materia y documentos aduaneros.';
comment on function logistica.get_estatus_comercio_exterior_cartaporte(bigint) is 'Obtiene avance de captura aduanera por mercancia.';

commit;
