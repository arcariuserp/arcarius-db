begin;

create schema if not exists logistica;

create table if not exists public.log_planifica_detalle_cofepris
(
    id bigserial primary key,
    id_log_planifica_detalle bigint not null,
    sector_cofepris varchar(2) not null,
    nombre_ingrediente_activo varchar(1000),
    nom_quimico varchar(150),
    denominacion_generica_prod varchar(50),
    denominacion_distintiva_prod varchar(50),
    fabricante varchar(240),
    fecha_caducidad date,
    lote_medicamento varchar(10),
    forma_farmaceutica varchar(2),
    condiciones_esp_transp varchar(2),
    registro_sanitario_folio_autorizacion varchar(15),
    permiso_importacion varchar(6),
    folio_impo_vucem varchar(25),
    num_cas varchar(15),
    razon_social_emp_imp varchar(80),
    num_reg_san_plag_cofepris varchar(60),
    datos_fabricante varchar(600),
    datos_formulador varchar(600),
    datos_maquilador varchar(600),
    uso_autorizado varchar(1000),
    constraint ux_log_planifica_detalle_cofepris_detalle
        unique (id_log_planifica_detalle),
    constraint ck_log_planifica_detalle_cofepris_sector
        check (sector_cofepris in ('01', '02', '03', '04', '05')),
    constraint ck_log_planifica_detalle_cofepris_forma
        check (forma_farmaceutica is null or forma_farmaceutica in
            ('01', '02', '03', '04', '05', '06', '07', '08', '09', '10',
             '11', '12', '13', '14', '15', '16', '17', '18', '19', '20')),
    constraint ck_log_planifica_detalle_cofepris_condiciones
        check (condiciones_esp_transp is null or condiciones_esp_transp in ('01', '02', '03', '04')),
    constraint ck_log_planifica_detalle_cofepris_sin_pipe
        check (concat_ws('', nombre_ingrediente_activo, nom_quimico,
            denominacion_generica_prod, denominacion_distintiva_prod,
            fabricante, lote_medicamento, registro_sanitario_folio_autorizacion,
            permiso_importacion, folio_impo_vucem, num_cas,
            razon_social_emp_imp, num_reg_san_plag_cofepris, datos_fabricante,
            datos_formulador, datos_maquilador, uso_autorizado) not like '%|%')
);

do $$
begin
    if not exists (
        select 1
          from pg_constraint
         where conname = 'log_planifica_detalle_cofepris_detalle_fk'
           and conrelid = 'public.log_planifica_detalle_cofepris'::regclass
    ) then
        alter table public.log_planifica_detalle_cofepris
            add constraint log_planifica_detalle_cofepris_detalle_fk
            foreign key (id_log_planifica_detalle)
            references public.log_planifica_detalle(id)
            on delete cascade;
    end if;
end;
$$;

comment on table public.log_planifica_detalle_cofepris is
    'Fotografia de los atributos COFEPRIS 3.1 emitidos dentro del nodo Mercancia de Carta Porte.';

create or replace function logistica.get_cofepris_cartaporte(
    p_id_log_planifica_detalle bigint
)
returns json
language plpgsql
stable
as $$
declare
    v_respuesta json;
begin
    if not exists (
        select 1
          from public.log_planifica_detalle
         where id = p_id_log_planifica_detalle
    ) then
        raise exception 'La mercancia % no existe.', p_id_log_planifica_detalle;
    end if;

    select json_build_object(
        'id_log_planifica_detalle', detalle.id,
        'aplica', cofepris.id is not null,
        'sector_cofepris', coalesce(cofepris.sector_cofepris, ''),
        'nombre_ingrediente_activo', coalesce(cofepris.nombre_ingrediente_activo, ''),
        'nom_quimico', coalesce(cofepris.nom_quimico, ''),
        'denominacion_generica_prod', coalesce(cofepris.denominacion_generica_prod,
            producto.medicamento_descripcion, ''),
        'denominacion_distintiva_prod', coalesce(cofepris.denominacion_distintiva_prod,
            producto.medicamento_distintivo, ''),
        'fabricante', coalesce(cofepris.fabricante, ''),
        'fecha_caducidad', coalesce(to_char(cofepris.fecha_caducidad, 'YYYY-MM-DD'),
            to_char(venta.fecha_vencimiento, 'YYYY-MM-DD'), ''),
        'lote_medicamento', coalesce(cofepris.lote_medicamento, ''),
        'forma_farmaceutica', coalesce(cofepris.forma_farmaceutica, ''),
        'condiciones_esp_transp', coalesce(cofepris.condiciones_esp_transp, ''),
        'registro_sanitario_folio_autorizacion',
            coalesce(cofepris.registro_sanitario_folio_autorizacion,
                producto.medicamento_registro_ssa, ''),
        'permiso_importacion', coalesce(cofepris.permiso_importacion, ''),
        'folio_impo_vucem', coalesce(cofepris.folio_impo_vucem, ''),
        'num_cas', coalesce(cofepris.num_cas, ''),
        'razon_social_emp_imp', coalesce(cofepris.razon_social_emp_imp, ''),
        'num_reg_san_plag_cofepris', coalesce(cofepris.num_reg_san_plag_cofepris, ''),
        'datos_fabricante', coalesce(cofepris.datos_fabricante, ''),
        'datos_formulador', coalesce(cofepris.datos_formulador, ''),
        'datos_maquilador', coalesce(cofepris.datos_maquilador, ''),
        'uso_autorizado', coalesce(cofepris.uso_autorizado, '')
    )
      into v_respuesta
      from public.log_planifica_detalle detalle
      left join public.log_planifica_detalle_cofepris cofepris
        on cofepris.id_log_planifica_detalle = detalle.id
      left join public.doc_venta_detalle venta
        on venta.id = detalle.id_doc_venta_detalle
      left join public.inv_producto producto
        on producto.id = coalesce(detalle.id_inv_producto, venta.id_inv_producto)
     where detalle.id = p_id_log_planifica_detalle;

    return v_respuesta;
end;
$$;

comment on function logistica.get_cofepris_cartaporte(bigint) is
    'Obtiene la fotografia COFEPRIS de una mercancia y propone datos disponibles en la venta y el producto.';

create or replace function logistica.set_cofepris_cartaporte(
    p_id_log_planifica_detalle bigint,
    p_datos jsonb
)
returns json
language plpgsql
as $$
declare
    v_sector text;
begin
    perform 1
      from public.log_planifica_detalle
     where id = p_id_log_planifica_detalle
     for update;

    if not found then
        raise exception 'La mercancia % no existe.', p_id_log_planifica_detalle;
    end if;

    v_sector := nullif(trim(p_datos ->> 'sector_cofepris'), '');

    if v_sector is null then
        delete from public.log_planifica_detalle_cofepris
         where id_log_planifica_detalle = p_id_log_planifica_detalle;

        return json_build_object(
            'id_log_planifica_detalle', p_id_log_planifica_detalle,
            'aplica', false,
            'eliminado', found
        );
    end if;

    if v_sector not in ('01', '02', '03', '04', '05') then
        raise exception 'La clave SectorCOFEPRIS % no es valida.', v_sector;
    end if;

    insert into public.log_planifica_detalle_cofepris (
        id_log_planifica_detalle, sector_cofepris, nombre_ingrediente_activo,
        nom_quimico, denominacion_generica_prod, denominacion_distintiva_prod,
        fabricante, fecha_caducidad, lote_medicamento, forma_farmaceutica,
        condiciones_esp_transp, registro_sanitario_folio_autorizacion,
        permiso_importacion, folio_impo_vucem, num_cas, razon_social_emp_imp,
        num_reg_san_plag_cofepris, datos_fabricante, datos_formulador,
        datos_maquilador, uso_autorizado
    ) values (
        p_id_log_planifica_detalle,
        v_sector,
        nullif(trim(p_datos ->> 'nombre_ingrediente_activo'), ''),
        nullif(trim(p_datos ->> 'nom_quimico'), ''),
        nullif(trim(p_datos ->> 'denominacion_generica_prod'), ''),
        nullif(trim(p_datos ->> 'denominacion_distintiva_prod'), ''),
        nullif(trim(p_datos ->> 'fabricante'), ''),
        nullif(trim(p_datos ->> 'fecha_caducidad'), '')::date,
        nullif(trim(p_datos ->> 'lote_medicamento'), ''),
        nullif(trim(p_datos ->> 'forma_farmaceutica'), ''),
        nullif(trim(p_datos ->> 'condiciones_esp_transp'), ''),
        nullif(trim(p_datos ->> 'registro_sanitario_folio_autorizacion'), ''),
        nullif(trim(p_datos ->> 'permiso_importacion'), ''),
        nullif(trim(p_datos ->> 'folio_impo_vucem'), ''),
        nullif(trim(p_datos ->> 'num_cas'), ''),
        nullif(trim(p_datos ->> 'razon_social_emp_imp'), ''),
        nullif(trim(p_datos ->> 'num_reg_san_plag_cofepris'), ''),
        nullif(trim(p_datos ->> 'datos_fabricante'), ''),
        nullif(trim(p_datos ->> 'datos_formulador'), ''),
        nullif(trim(p_datos ->> 'datos_maquilador'), ''),
        nullif(trim(p_datos ->> 'uso_autorizado'), '')
    )
    on conflict (id_log_planifica_detalle) do update set
        sector_cofepris = excluded.sector_cofepris,
        nombre_ingrediente_activo = excluded.nombre_ingrediente_activo,
        nom_quimico = excluded.nom_quimico,
        denominacion_generica_prod = excluded.denominacion_generica_prod,
        denominacion_distintiva_prod = excluded.denominacion_distintiva_prod,
        fabricante = excluded.fabricante,
        fecha_caducidad = excluded.fecha_caducidad,
        lote_medicamento = excluded.lote_medicamento,
        forma_farmaceutica = excluded.forma_farmaceutica,
        condiciones_esp_transp = excluded.condiciones_esp_transp,
        registro_sanitario_folio_autorizacion = excluded.registro_sanitario_folio_autorizacion,
        permiso_importacion = excluded.permiso_importacion,
        folio_impo_vucem = excluded.folio_impo_vucem,
        num_cas = excluded.num_cas,
        razon_social_emp_imp = excluded.razon_social_emp_imp,
        num_reg_san_plag_cofepris = excluded.num_reg_san_plag_cofepris,
        datos_fabricante = excluded.datos_fabricante,
        datos_formulador = excluded.datos_formulador,
        datos_maquilador = excluded.datos_maquilador,
        uso_autorizado = excluded.uso_autorizado;

    return json_build_object(
        'id_log_planifica_detalle', p_id_log_planifica_detalle,
        'aplica', true,
        'sector_cofepris', v_sector
    );
end;
$$;

comment on function logistica.set_cofepris_cartaporte(bigint, jsonb) is
    'Guarda o retira atomicamente los atributos COFEPRIS de una mercancia de Carta Porte.';

create or replace function logistica.get_estatus_cofepris_cartaporte(
    p_id_log_planifica bigint
)
returns json
language sql
stable
as $$
    select coalesce(json_agg(row_to_json(datos) order by datos.id_log_planifica_detalle), '[]'::json)
      from (
        select detalle.id as id_log_planifica_detalle,
               cofepris.id is not null as aplica,
               coalesce(cofepris.sector_cofepris, '') as sector_cofepris
          from public.log_planifica_detalle detalle
          left join public.log_planifica_detalle_cofepris cofepris
            on cofepris.id_log_planifica_detalle = detalle.id
         where detalle.id_log_planifica = p_id_log_planifica
      ) datos;
$$;

comment on function logistica.get_estatus_cofepris_cartaporte(bigint) is
    'Obtiene el indicador COFEPRIS de cada mercancia sin modificar el contrato del listado principal.';

commit;

