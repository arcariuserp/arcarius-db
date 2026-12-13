-- PostgreSQL 13+. Requiere cliente_domicilio.centrotrabajo y
-- conf_registro_patronal.id_conf_empresa en la base desplegada.
begin;
set local lock_timeout = '10s';
do $$
begin
    perform d.centrotrabajo from public.cliente_domicilio d limit 0;
    perform rp.id_conf_empresa from public.conf_registro_patronal rp limit 0;
    perform 'venta.get_contrato_variables(bigint)'::regprocedure;
    if (select count(*) from pg_attribute where attrelid='public.nom_registro'::regclass
        and attname in ('entra','sale') and atttypid='timestamptz'::regtype and not attisdropped) <> 2 then
        raise exception 'REPSE requiere que nom_registro.entra y sale conserven la zona horaria.';
    end if;
end;
$$;

create table rrhh.repse_acceso (
    id bigserial primary key,
    id_rh_empleado bigint not null references public.rh_empleado(id),
    id_conf_empresa bigint not null references public.conf_empresa(id),
    puede_editar boolean not null default false,
    unique (id_rh_empleado, id_conf_empresa)
);

create table rrhh.repse_expediente (
    id bigserial primary key,
    id_conf_empresa bigint not null references public.conf_empresa(id),
    id_cliente_contrato_cliente bigint not null unique references public.cliente_contrato_cliente(id),
    numero varchar not null check (btrim(numero) <> ''),
    tipo varchar not null check (btrim(tipo) <> ''),
    objeto text not null check (btrim(objeto) <> ''),
    importe numeric(18,6) check (importe >= 0),
    id_fin_moneda bigint not null references public.fin_moneda(id),
    modalidad varchar not null check (modalidad in ('manual','asistencia','mixta')),
    id_rh_empleado_registro bigint not null references public.rh_empleado(id),
    fecha_registro timestamptz not null default now(),
    unique (id_conf_empresa, numero)
);

create table rrhh.repse_cotizacion (
    id bigserial primary key,
    id_repse_expediente bigint not null references rrhh.repse_expediente(id),
    id_doc_venta_encabezado bigint not null references public.doc_venta_encabezado(id),
    base boolean not null,
    subtotal numeric,
    tipo_cambio numeric,
    id_fin_moneda bigint not null references public.fin_moneda(id),
    unique (id_repse_expediente, id_doc_venta_encabezado)
);
create unique index repse_cotizacion_base on rrhh.repse_cotizacion(id_repse_expediente) where base;

create table rrhh.repse_centro (
    id bigserial primary key,
    id_repse_expediente bigint not null references rrhh.repse_expediente(id),
    id_cliente_domicilio bigint not null references public.cliente_domicilio(id),
    id_crm_proyecto bigint references public.crm_proyecto(id),
    domicilio jsonb not null,
    fecha_inicial date not null,
    fecha_final date check (fecha_final >= fecha_inicial),
    unique (id_repse_expediente, id_cliente_domicilio, fecha_inicial)
);

create table rrhh.repse_asignacion (
    id bigserial primary key,
    id_repse_centro bigint not null references rrhh.repse_centro(id),
    id_rh_empleado bigint not null references public.rh_empleado(id),
    id_conf_registro_patronal bigint references public.conf_registro_patronal(id),
    fecha_inicial date not null,
    fecha_final date check (fecha_final >= fecha_inicial),
    unique (id_repse_centro, id_rh_empleado, fecha_inicial)
);

create table rrhh.repse_servicio (
    id bigserial primary key,
    id_repse_asignacion bigint not null references rrhh.repse_asignacion(id),
    id_nom_registro bigint references public.nom_registro(id),
    fecha date not null,
    inicio timestamptz,
    fin timestamptz,
    horas numeric(12,4) check (horas > 0 and horas <= 24),
    observaciones text not null default '',
    revisado boolean not null default false,
    anulado boolean not null default false,
    id_rh_empleado_registro bigint not null references public.rh_empleado(id),
    fecha_registro timestamptz not null default now(),
    check ((inicio is null and fin is null) or (inicio is not null and fin is not null and fin > inicio))
);
create index repse_servicio_asignacion_fecha on rrhh.repse_servicio(id_repse_asignacion, fecha);
create index repse_servicio_checadas on rrhh.repse_servicio(id_nom_registro) where id_nom_registro is not null;
create index repse_asignacion_empleado on rrhh.repse_asignacion(id_rh_empleado);

create table rrhh.repse_bitacora (
    id bigserial primary key,
    id_repse_expediente bigint not null references rrhh.repse_expediente(id),
    operacion text not null,
    anterior jsonb,
    motivo text,
    id_rh_empleado bigint not null references public.rh_empleado(id),
    fecha_registro timestamptz not null default now()
);

-- Catálogos limitados por contexto; nunca expone credenciales, certificados o biométricos.
create function rrhh.repse_consultar(p_usuario bigint, p_accion text, p_id bigint, p_cliente bigint, p_busqueda text)
returns jsonb language plpgsql stable as $$
declare r jsonb; v_empresa bigint; v_cliente bigint; v_editar boolean;
begin
    if not exists (select 1 from rrhh.repse_acceso where id_rh_empleado=p_usuario) then
        raise exception 'No tiene acceso a Servicios especializados.' using errcode='42501';
    end if;
    if p_accion in ('catalogos','clientes','cliente') and not exists (
        select 1 from rrhh.repse_acceso where id_rh_empleado=p_usuario and puede_editar
    ) then
        raise exception 'No tiene permiso de edición en Servicios especializados.' using errcode='42501';
    end if;
    case p_accion
    when 'listado' then
        select jsonb_agg(to_jsonb(x) order by x.numero) into r from (
            select e.id::text, e.numero, c.nombre as cliente, em.nombre as empresa, k.fecha_inicia, k.fecha_termina
            from rrhh.repse_expediente e
            join rrhh.repse_acceso a on a.id_conf_empresa=e.id_conf_empresa and a.id_rh_empleado=p_usuario
            join public.cliente_contrato_cliente k on k.id=e.id_cliente_contrato_cliente
            join public.cliente c on c.id=k.id_cliente
            join public.conf_empresa em on em.id=e.id_conf_empresa
            where p_busqueda='' or concat_ws(' ',e.numero,c.nombre,c.rfc,e.objeto,em.nombre) ilike '%' || p_busqueda || '%'
        ) x;
    when 'catalogos' then
        select jsonb_build_object(
            'empresas', (select coalesce(jsonb_agg(jsonb_build_object('id',e.id::text,'nombre',e.nombre) order by e.nombre),'[]')
                from public.conf_empresa e join rrhh.repse_acceso a on a.id_conf_empresa=e.id
                where a.id_rh_empleado=p_usuario and a.puede_editar),
            'monedas', (select coalesce(jsonb_agg(jsonb_build_object('id',id::text,'nombre',simbolo2) order by simbolo2),'[]') from public.fin_moneda),
            'plantillas', (select coalesce(jsonb_agg(jsonb_build_object('id',id::text,'nombre',descripcion) order by descripcion),'[]')
                from public.cliente_contrato where nullif(btrim(contrato),'') is not null)
        ) into r;
    when 'clientes' then
        select jsonb_agg(to_jsonb(x)) into r from (
            select id::text, concat_ws(' — ', concat_ws(' ',nombre,paterno,materno),rfc) as nombre
            from public.cliente where length(trim(p_busqueda)) >= 2
            and concat_ws(' ',nombre,paterno,materno,rfc) ilike '%' || trim(p_busqueda) || '%'
            order by nombre,id limit 50
        ) x;
    when 'cliente' then
        select jsonb_build_object(
            'contratos', (select coalesce(jsonb_agg(jsonb_build_object('id',k.id::text,'nombre',concat_ws(' — ',t.descripcion,k.fecha,k.id)) order by k.fecha desc),'[]')
                from public.cliente_contrato_cliente k join public.cliente_contrato t on t.id=k.id_cliente_contrato
                where k.id_cliente=p_cliente and not exists(select 1 from rrhh.repse_expediente e where e.id_cliente_contrato_cliente=k.id)),
            'cotizaciones', (select coalesce(jsonb_agg(to_jsonb(x)),'[]') from (
                select v.id::text, v.folio::text, v.fecha::date, v.id_doc_estatus::text, v.id_fin_moneda::text, m.simbolo2 as moneda,
                    v.tc_general as tipo_cambio, s.subtotal
                from public.doc_venta_encabezado v join public.fin_moneda m on m.id=v.id_fin_moneda
                cross join lateral (select sum(d.importe) subtotal from public.doc_venta_detalle d where d.id_doc_venta_encabezado=v.id) s
                where v.id_cliente=p_cliente and v.id_doc_tipo=1032 and v.id_doc_estatus in (21,4)
                order by v.fecha desc,v.id desc
            ) x),
            'centros', (select coalesce(jsonb_agg(jsonb_build_object('id',id::text,'nombre',concat_ws(' — ',nombre,calle,num_ext,cp)) order by nombre),'[]')
                from public.cliente_domicilio where id_cliente=p_cliente and centrotrabajo is true),
            'proyectos', (select coalesce(jsonb_agg(jsonb_build_object('id',id::text,'nombre',descripcion) order by descripcion),'[]')
                from public.crm_proyecto where id_cliente=p_cliente)
        ) into r;
    else
        select e.id_conf_empresa,k.id_cliente,a.puede_editar into v_empresa,v_cliente,v_editar
        from rrhh.repse_expediente e join public.cliente_contrato_cliente k on k.id=e.id_cliente_contrato_cliente
        join rrhh.repse_acceso a on a.id_conf_empresa=e.id_conf_empresa and a.id_rh_empleado=p_usuario
        where e.id=p_id;
        if not found then raise exception 'Expediente no disponible.' using errcode='42501'; end if;
        case p_accion
        when 'empleados' then
            select jsonb_agg(to_jsonb(x)) into r from (
                select id::text, concat_ws(' ',nombre,paterno,materno) as nombre
                from public.rh_empleado where id_conf_empresa=v_empresa and length(trim(p_busqueda)) >= 2
                and concat_ws(' ',nombre,paterno,materno,codigo) ilike '%' || trim(p_busqueda) || '%'
                order by nombre,id limit 50
            ) x;
        when 'asistencias' then
            select jsonb_agg(to_jsonb(x)) into r from (
                select n.id::text, concat_ws(' — ',n.entra::text,n.sale::text) as nombre
                from rrhh.repse_asignacion a join rrhh.repse_centro ce on ce.id=a.id_repse_centro
                join public.nom_registro n on n.id_rh_empleado=a.id_rh_empleado
                where a.id=p_cliente and ce.id_repse_expediente=p_id and n.fecha=nullif(p_busqueda,'')::date
                and n.fecha>=a.fecha_inicial and (a.fecha_final is null or n.fecha<=a.fecha_final)
                and n.entra is not null and n.sale>n.entra and coalesce(n.falta,0)=0 and n.id_nom_vacaciones is null
                order by n.entra,n.id
            ) x;
        when 'detalle' then
            select jsonb_build_object(
                'id',e.id::text,'numero',e.numero,'tipo',e.tipo,'objeto',e.objeto,'importe',e.importe,'moneda',m.simbolo2,
                'cliente',c.nombre,'empresa',em.nombre,'fecha_inicia',k.fecha_inicia,'fecha_termina',k.fecha_termina,
                'id_cliente',c.id::text,'contrato',k.contrato,'modalidad',e.modalidad,'puede_editar',v_editar,
                'cotizaciones',(select coalesce(jsonb_agg(to_jsonb(x)),'[]') from (
                    select q.id::text,v.folio::text,q.base,q.subtotal,f.simbolo2 as moneda,q.tipo_cambio
                    from rrhh.repse_cotizacion q join public.doc_venta_encabezado v on v.id=q.id_doc_venta_encabezado
                    join public.fin_moneda f on f.id=q.id_fin_moneda where q.id_repse_expediente=e.id order by q.base desc,q.id) x),
                'centros',(select coalesce(jsonb_agg(to_jsonb(x)),'[]') from (
                    select ce.id::text,ce.domicilio->>'nombre' as nombre, ce.fecha_inicial,ce.fecha_final,p.descripcion as proyecto
                    from rrhh.repse_centro ce left join public.crm_proyecto p on p.id=ce.id_crm_proyecto
                    where ce.id_repse_expediente=e.id order by ce.id) x),
                'registros',(select coalesce(jsonb_agg(jsonb_build_object('id',id::text,'nombre',registro) order by registro),'[]')
                    from public.conf_registro_patronal where id_conf_empresa=v_empresa),
                'asignaciones',(select coalesce(jsonb_agg(to_jsonb(x)),'[]') from (
                    select a.id::text,concat_ws(' ',h.nombre,h.paterno,h.materno) as empleado,ce.domicilio->>'nombre' as centro,
                        a.fecha_inicial,a.fecha_final,rp.registro
                    from rrhh.repse_asignacion a join rrhh.repse_centro ce on ce.id=a.id_repse_centro
                    join public.rh_empleado h on h.id=a.id_rh_empleado left join public.conf_registro_patronal rp on rp.id=a.id_conf_registro_patronal
                    where ce.id_repse_expediente=e.id order by a.id) x),
                'servicios',(select coalesce(jsonb_agg(to_jsonb(x)),'[]') from (
                    select s.id::text,s.fecha,s.horas,s.revisado,s.anulado,s.id_nom_registro::text,s.observaciones,
                        concat_ws(' ',h.nombre,h.paterno,h.materno) as empleado,ce.domicilio->>'nombre' as centro
                    from rrhh.repse_servicio s join rrhh.repse_asignacion a on a.id=s.id_repse_asignacion
                    join rrhh.repse_centro ce on ce.id=a.id_repse_centro join public.rh_empleado h on h.id=a.id_rh_empleado
                    where ce.id_repse_expediente=e.id order by s.fecha desc,s.id desc) x)
            ) into r from rrhh.repse_expediente e join public.cliente_contrato_cliente k on k.id=e.id_cliente_contrato_cliente
            join public.cliente c on c.id=k.id_cliente join public.conf_empresa em on em.id=e.id_conf_empresa
            join public.fin_moneda m on m.id=e.id_fin_moneda where e.id=p_id;
        else raise exception 'Consulta no reconocida.' using errcode='23514';
        end case;
    end case;
    return coalesce(r,'[]'::jsonb);
end;
$$;

-- Renderiza una sola vez cada segmento; el valor de una variable no se vuelve a interpretar.
create function rrhh.repse_contrato_html(p_contrato bigint, p_expediente bigint)
returns text language plpgsql stable as $$
declare v_plantilla text; v_vars jsonb; v_partes text[]; v_marca text[]; v_valor text; v_html text:='';
begin
    select t.contrato, venta.get_contrato_variables(k.id) || jsonb_build_object(
        'ContratoNumero',e.numero,'ContratoTipo',e.tipo,'ContratoObjeto',e.objeto,
        'ContratoMonto',e.importe,'ContratoMoneda',m.simbolo2,'EmpresaNombre',em.nombre,
        'EmpresaRFC',em.rfc,'EmpresaRepresentante',em.representante)
    into v_plantilla,v_vars
    from public.cliente_contrato_cliente k join public.cliente_contrato t on t.id=k.id_cliente_contrato
    join rrhh.repse_expediente e on e.id=p_expediente and e.id_cliente_contrato_cliente=k.id
    join public.conf_empresa em on em.id=e.id_conf_empresa join public.fin_moneda m on m.id=e.id_fin_moneda
    where k.id=p_contrato;
    if nullif(btrim(v_plantilla),'') is null then
        raise exception 'La plantilla no contiene un contrato HTML.' using errcode='23514';
    end if;
    v_partes := regexp_split_to_array(v_plantilla, '\$\{[A-Za-z_][A-Za-z0-9_]*\}');
    v_html := v_partes[1];
    if cardinality(v_partes)>1 then
        declare i integer:=2;
        begin
            for v_marca in select regexp_matches(v_plantilla,'\$\{([A-Za-z_][A-Za-z0-9_]*)\}','g') loop
                if not (v_vars ? v_marca[1]) then
                    raise exception 'Variable de contrato no disponible: %',v_marca[1] using errcode='23514';
                end if;
                v_valor := coalesce(v_vars->>v_marca[1],'');
                v_valor := replace(replace(replace(replace(replace(v_valor,'&','&amp;'),'<','&lt;'),'>','&gt;'),'"','&quot;'),'''','&#39;');
                v_html := v_html || v_valor || v_partes[i];
                i := i+1;
            end loop;
        end;
    end if;
    return v_html;
end;
$$;

-- Operaciones con identidad del token; una llamada equivale a una transacción.
create function rrhh.repse_guardar(p_usuario bigint,p_accion text,p_id bigint,p_dato jsonb)
returns jsonb language plpgsql as $$
declare
    v_id bigint; v_otro bigint; v_empresa bigint; v_cliente bigint; v_contrato bigint;
    v_desde date; v_hasta date; v_fecha date; v_firma date;
    v_inicio timestamptz; v_fin timestamptz; v_horas numeric; v_modo text; v_html text; v_motivo text;
    v_previo jsonb; v_centro rrhh.repse_centro%rowtype;
    v_asig rrhh.repse_asignacion%rowtype; v_serv rrhh.repse_servicio%rowtype;
    v_chec public.nom_registro%rowtype;
begin
    if p_accion='crear' then
        v_empresa := nullif(p_dato->>'id_conf_empresa','')::bigint;
        v_cliente := nullif(p_dato->>'id_cliente','')::bigint;
        if not exists(select 1 from rrhh.repse_acceso where id_rh_empleado=p_usuario and id_conf_empresa=v_empresa and puede_editar) then
            raise exception 'No tiene permiso de edición para esta empresa.' using errcode='42501';
        end if;
        v_contrato := nullif(p_dato->>'id_cliente_contrato_cliente','')::bigint;
        if v_contrato is null then
            v_firma := nullif(p_dato->>'fecha','')::date;
            v_desde := nullif(p_dato->>'fecha_inicia','')::date;
            v_hasta := nullif(p_dato->>'fecha_termina','')::date;
            if v_firma is null or v_desde is null or v_hasta<v_desde then
                raise exception 'Capture firma y vigencia válidas.' using errcode='23514';
            end if;
            insert into public.cliente_contrato_cliente(id_cliente_contrato,id_cliente,fecha,fecha_inicia,fecha_termina,contrato)
            select id,v_cliente,v_firma,v_desde,v_hasta,'' from public.cliente_contrato
            where id=nullif(p_dato->>'id_cliente_contrato','')::bigint and nullif(btrim(contrato),'') is not null returning id into v_contrato;
            if not found then raise exception 'Seleccione una plantilla de contrato HTML.' using errcode='23514'; end if;
        elsif not exists(select 1 from public.cliente_contrato_cliente where id=v_contrato and id_cliente=v_cliente) then
            raise exception 'El contrato no pertenece al beneficiario.' using errcode='23514';
        end if;
        insert into rrhh.repse_expediente(id_conf_empresa,id_cliente_contrato_cliente,numero,tipo,objeto,importe,id_fin_moneda,modalidad,id_rh_empleado_registro)
        values(v_empresa,v_contrato,btrim(p_dato->>'numero'),btrim(p_dato->>'tipo'),btrim(p_dato->>'objeto'),
            nullif(p_dato->>'importe','')::numeric,(p_dato->>'id_fin_moneda')::bigint,p_dato->>'modalidad',p_usuario)
        returning id into p_id;
        if nullif(p_dato->>'id_cliente_contrato_cliente','') is null then
            update public.cliente_contrato_cliente set contrato=rrhh.repse_contrato_html(v_contrato,p_id) where id=v_contrato;
        end if;
        v_otro := nullif(p_dato->>'id_doc_venta_encabezado','')::bigint;
        if v_otro is not null then
            perform rrhh.repse_guardar(p_usuario,'cotizacion',p_id,jsonb_build_object('id',v_otro));
        end if;
        return jsonb_build_object('id',p_id::text);
    end if;

    select e.id_conf_empresa,k.id_cliente,k.id,k.fecha_inicia,k.fecha_termina,e.modalidad
    into v_empresa,v_cliente,v_contrato,v_desde,v_hasta,v_modo
    from rrhh.repse_expediente e join public.cliente_contrato_cliente k on k.id=e.id_cliente_contrato_cliente
    join rrhh.repse_acceso ac on ac.id_conf_empresa=e.id_conf_empresa and ac.id_rh_empleado=p_usuario and ac.puede_editar
    where e.id=p_id for update of e,k;
    if not found then raise exception 'Expediente sin acceso de edición.' using errcode='42501'; end if;
    v_otro := nullif(p_dato->>'id','')::bigint;
    v_motivo := nullif(btrim(p_dato->>'motivo'),'');
    if p_accion in ('cerrar_centro','cerrar_asignacion') and v_motivo is null then
        raise exception 'Indique el motivo del cierre.' using errcode='23514';
    end if;
    case p_accion
    when 'cotizacion' then
        insert into rrhh.repse_cotizacion(id_repse_expediente,id_doc_venta_encabezado,base,subtotal,tipo_cambio,id_fin_moneda)
        select p_id,v.id,not exists(select 1 from rrhh.repse_cotizacion where id_repse_expediente=p_id),
            (select sum(d.importe) from public.doc_venta_detalle d where d.id_doc_venta_encabezado=v.id),v.tc_general,v.id_fin_moneda
        from public.doc_venta_encabezado v where v.id=v_otro and v.id_cliente=v_cliente and v.id_doc_tipo=1032 and v.id_doc_estatus in(21,4)
        returning id into v_id;
        if not found then raise exception 'Seleccione una cotización autorizada o convertida del beneficiario.' using errcode='23514'; end if;
    when 'regenerar' then
        if v_motivo is null then raise exception 'Indique el motivo de la regeneración.' using errcode='23514'; end if;
        select jsonb_build_object('contrato',k.contrato,'numero',e.numero,'tipo',e.tipo,'objeto',e.objeto,'importe',e.importe)
        into v_previo from public.cliente_contrato_cliente k join rrhh.repse_expediente e on e.id_cliente_contrato_cliente=k.id
        where e.id=p_id;
        update rrhh.repse_expediente set numero=btrim(p_dato->>'numero'),tipo=btrim(p_dato->>'tipo'),
            objeto=btrim(p_dato->>'objeto'),importe=nullif(p_dato->>'importe','')::numeric where id=p_id;
        v_html := rrhh.repse_contrato_html(v_contrato,p_id);
        update public.cliente_contrato_cliente set contrato=v_html where id=v_contrato;
    when 'centro' then
        v_fecha := (p_dato->>'fecha_inicial')::date;
        v_firma := nullif(p_dato->>'fecha_final','')::date;
        if v_fecha is null or v_fecha<v_desde or (v_hasta is not null and (v_fecha>v_hasta or v_firma>v_hasta)) then
            raise exception 'La vigencia del centro debe estar dentro del contrato.' using errcode='23514';
        end if;
        v_id := nullif(p_dato->>'id_crm_proyecto','')::bigint;
        if v_id is not null and not exists(select 1 from public.crm_proyecto where id=v_id and id_cliente=v_cliente) then
            raise exception 'El proyecto no pertenece al beneficiario.' using errcode='23514';
        end if;
        if exists(select 1 from rrhh.repse_centro c where c.id_repse_expediente=p_id and c.id_cliente_domicilio=v_otro
            and c.fecha_inicial<=coalesce(v_firma,'infinity') and v_fecha<=coalesce(c.fecha_final,'infinity')) then
            raise exception 'El centro ya está vinculado durante ese periodo.' using errcode='23514';
        end if;
        insert into rrhh.repse_centro(id_repse_expediente,id_cliente_domicilio,id_crm_proyecto,domicilio,fecha_inicial,fecha_final)
        select p_id,d.id,v_id,jsonb_build_object('nombre',d.nombre,'calle',d.calle,'num_ext',d.num_ext,'num_int',d.num_int,
            'colonia',d.colonia,'cp',d.cp,'localidad',d.localidad,'id_municipio',d.id_municipio,'id_estado',d.id_estado),
            v_fecha,coalesce(v_firma,v_hasta)
        from public.cliente_domicilio d where d.id=v_otro and d.id_cliente=v_cliente and d.centrotrabajo is true returning id into v_id;
        if not found then raise exception 'Seleccione un centro de trabajo habilitado del beneficiario.' using errcode='23514'; end if;
    when 'asignacion' then
        select * into v_centro from rrhh.repse_centro where id=v_otro and id_repse_expediente=p_id;
        if not found then raise exception 'Centro no disponible para el expediente.' using errcode='23514'; end if;
        v_fecha := (p_dato->>'fecha_inicial')::date;
        v_firma := coalesce(nullif(p_dato->>'fecha_final','')::date,v_centro.fecha_final,v_hasta);
        if v_fecha is null or v_fecha<v_centro.fecha_inicial or v_firma<v_fecha or v_firma>v_centro.fecha_final or v_firma>v_hasta then
            raise exception 'La asignación debe estar dentro de la vigencia del centro.' using errcode='23514';
        end if;
        v_otro := (p_dato->>'id_rh_empleado')::bigint;
        if not exists(select 1 from public.rh_empleado where id=v_otro and id_conf_empresa=v_empresa) then
            raise exception 'El empleado no pertenece a la empresa prestadora.' using errcode='23514';
        end if;
        v_id := nullif(p_dato->>'id_conf_registro_patronal','')::bigint;
        if v_id is not null and not exists(select 1 from public.conf_registro_patronal
            where id=v_id and id_conf_empresa=v_empresa and (fecha_inicial is null or v_fecha>=fecha_inicial::date)
            and (fecha_final is null or (v_firma is not null and v_firma<=fecha_final::date))) then
            raise exception 'El registro patronal no corresponde a la empresa o vigencia.' using errcode='23514';
        end if;
        if exists(select 1 from rrhh.repse_asignacion where id_repse_centro=v_centro.id and id_rh_empleado=v_otro
            and fecha_inicial<=coalesce(v_firma,'infinity') and v_fecha<=coalesce(fecha_final,'infinity')) then
            raise exception 'El empleado ya está asignado al centro durante ese periodo.' using errcode='23514';
        end if;
        insert into rrhh.repse_asignacion(id_repse_centro,id_rh_empleado,id_conf_registro_patronal,fecha_inicial,fecha_final)
        values(v_centro.id,v_otro,v_id,v_fecha,v_firma) returning id into v_id;
    when 'cerrar_centro' then
        v_fecha := nullif(p_dato->>'fecha_final','')::date;
        select * into v_centro from rrhh.repse_centro where id=v_otro and id_repse_expediente=p_id;
        if not found or v_fecha is null or v_fecha<v_centro.fecha_inicial or v_fecha>v_centro.fecha_final then
            raise exception 'La fecha final del centro no es válida.' using errcode='23514';
        end if;
        if exists(select 1 from rrhh.repse_asignacion where id_repse_centro=v_centro.id
            and (fecha_final is null or fecha_final>v_fecha)) then
            raise exception 'Cierre primero las asignaciones que exceden la fecha final del centro.' using errcode='23514';
        end if;
        v_previo := to_jsonb(v_centro);
        update rrhh.repse_centro set fecha_final=v_fecha where id=v_centro.id;
        v_id := v_centro.id;
    when 'cerrar_asignacion' then
        v_fecha := nullif(p_dato->>'fecha_final','')::date;
        select a.* into v_asig from rrhh.repse_asignacion a join rrhh.repse_centro c on c.id=a.id_repse_centro
        where a.id=v_otro and c.id_repse_expediente=p_id;
        if not found or v_fecha is null or v_fecha<v_asig.fecha_inicial or v_fecha>v_asig.fecha_final then
            raise exception 'La fecha final de la asignación no es válida.' using errcode='23514';
        end if;
        if exists(select 1 from rrhh.repse_servicio where id_repse_asignacion=v_asig.id and not anulado and fecha>v_fecha) then
            raise exception 'La fecha final no puede excluir servicios vigentes.' using errcode='23514';
        end if;
        v_previo := to_jsonb(v_asig);
        update rrhh.repse_asignacion set fecha_final=v_fecha where id=v_asig.id;
        v_id := v_asig.id;
    when 'servicio' then
        select a.* into v_asig from rrhh.repse_asignacion a join rrhh.repse_centro c on c.id=a.id_repse_centro
        where a.id=v_otro and c.id_repse_expediente=p_id;
        if not found then raise exception 'Asignación no disponible para el expediente.' using errcode='23514'; end if;
        -- Serializa las altas del mismo trabajador también entre expedientes.
        perform 1 from public.rh_empleado where id=v_asig.id_rh_empleado for update;
        v_fecha := nullif(p_dato->>'fecha','')::date;
        v_inicio := nullif(p_dato->>'inicio','')::timestamptz;
        v_fin := nullif(p_dato->>'fin','')::timestamptz;
        v_horas := nullif(p_dato->>'horas','')::numeric;
        v_otro := nullif(p_dato->>'id_nom_registro','')::bigint;
        if (v_modo='manual' and v_otro is not null) or (v_modo='asistencia' and v_otro is null) then
            raise exception 'El origen del servicio no corresponde a la modalidad del expediente.' using errcode='23514';
        end if;
        if v_otro is not null then
            select * into v_chec from public.nom_registro where id=v_otro and id_rh_empleado=v_asig.id_rh_empleado;
            if not found or v_chec.entra is null or v_chec.sale is null or v_chec.sale<=v_chec.entra
                or coalesce(v_chec.falta,0)>0 or v_chec.id_nom_vacaciones is not null then
                raise exception 'La asistencia no es una jornada válida del trabajador.' using errcode='23514';
            end if;
            v_fecha := v_chec.fecha;
            if v_inicio is null and v_fin is null then
                v_inicio := v_chec.entra;
                v_fin := v_chec.sale;
                if exists(select 1 from rrhh.repse_asignacion otra
                    where otra.id<>v_asig.id and otra.id_rh_empleado=v_asig.id_rh_empleado
                    and v_fecha>=otra.fecha_inicial and v_fecha<=coalesce(otra.fecha_final,'infinity')) then
                    raise exception 'El trabajador tiene varias asignaciones: indique el tramo de este servicio.' using errcode='23514';
                end if;
            elsif v_inicio<v_chec.entra or v_fin>v_chec.sale then
                raise exception 'El tramo debe estar dentro de la jornada.' using errcode='23514';
            end if;
        end if;
        if v_fecha is null or v_fecha<v_asig.fecha_inicial or v_fecha>v_asig.fecha_final or v_fecha>v_hasta then
            raise exception 'La fecha del servicio debe estar dentro de la asignación.' using errcode='23514';
        end if;
        if (v_inicio is null) <> (v_fin is null) or v_fin<=v_inicio then
            raise exception 'Capture un intervalo de servicio válido.' using errcode='23514';
        end if;
        if v_inicio is not null then v_horas := round((extract(epoch from v_fin-v_inicio)/3600)::numeric,4); end if;
        if exists(select 1 from rrhh.repse_servicio s join rrhh.repse_asignacion a on a.id=s.id_repse_asignacion
            where a.id_rh_empleado=v_asig.id_rh_empleado and not s.anulado
            and ((s.inicio is not null and v_inicio is not null and s.inicio<v_fin and v_inicio<s.fin)
                or ((s.inicio is null or v_inicio is null) and s.fecha=v_fecha and s.id_repse_asignacion=v_asig.id))) then
            raise exception 'El servicio duplica o traslapa otro registro del trabajador.' using errcode='23514';
        end if;
        insert into rrhh.repse_servicio(id_repse_asignacion,id_nom_registro,fecha,inicio,fin,horas,observaciones,id_rh_empleado_registro)
        values(v_asig.id,v_otro,v_fecha,v_inicio,v_fin,v_horas,coalesce(p_dato->>'observaciones',''),p_usuario) returning id into v_id;
    when 'revisar','anular' then
        select s.* into v_serv from rrhh.repse_servicio s join rrhh.repse_asignacion a on a.id=s.id_repse_asignacion
        join rrhh.repse_centro c on c.id=a.id_repse_centro where s.id=v_otro and c.id_repse_expediente=p_id and not s.anulado;
        if not found then raise exception 'Servicio no disponible.' using errcode='23514'; end if;
        if p_accion='anular' and v_motivo is null then raise exception 'Indique el motivo de la anulación.' using errcode='23514'; end if;
        if p_accion='revisar' and v_serv.revisado then return jsonb_build_object('id',v_serv.id::text); end if;
        v_previo := to_jsonb(v_serv);
        update rrhh.repse_servicio set revisado=(p_accion='revisar'),anulado=(p_accion='anular') where id=v_serv.id;
        v_id := v_serv.id;
    else raise exception 'Operación no reconocida.' using errcode='23514';
    end case;
    insert into rrhh.repse_bitacora(id_repse_expediente,operacion,anterior,motivo,id_rh_empleado)
    values(p_id,p_accion,coalesce(v_previo,jsonb_build_object('id',v_id::text)),v_motivo,p_usuario);
    return jsonb_build_object('id',coalesce(v_id,p_id)::text);
end;
$$;

-- Datos internos revisados. Una fila por servicio, sin asumir reglas de días oficiales.
create function rrhh.repse_reporte(p_usuario bigint,p_id bigint,p_desde date,p_hasta date)
returns jsonb language plpgsql stable as $$
declare r jsonb;
begin
    if not exists(select 1 from rrhh.repse_expediente e join rrhh.repse_acceso ac
        on ac.id_conf_empresa=e.id_conf_empresa and ac.id_rh_empleado=p_usuario where e.id=p_id) then
        raise exception 'Expediente no disponible.' using errcode='42501';
    end if;
    if p_desde is null or p_hasta is null or p_hasta<p_desde then
        raise exception 'Indique un periodo de reporte válido.' using errcode='23514';
    end if;
    select jsonb_agg(to_jsonb(x)) into r from (
        select e.numero,e.tipo,e.objeto,e.importe,m.simbolo2 moneda,k.fecha_inicia,k.fecha_termina,
            em.nombre empresa,em.rfc rfc_empresa,
            concat_ws(' ',cl.nombre,cl.paterno,cl.materno) beneficiario,cl.rfc rfc_beneficiario,
            fiscal.domicilio_fiscal,cl.correo contacto,
            concat_ws(' ',h.nombre,h.paterno,h.materno) empleado,h.rfc,h.nss,h.curp,
            rp.registro,c.domicilio->>'nombre' centro,
            concat_ws(' ',c.domicilio->>'calle',c.domicilio->>'num_ext',c.domicilio->>'num_int',
              c.domicilio->>'colonia',c.domicilio->>'localidad',c.domicilio->>'cp') domicilio_centro,
            s.fecha,s.horas,s.inicio,s.fin,sal.sbc,sal.id::text id_rh_salario
        from rrhh.repse_expediente e join public.cliente_contrato_cliente k on k.id=e.id_cliente_contrato_cliente
        join public.cliente cl on cl.id=k.id_cliente join public.conf_empresa em on em.id=e.id_conf_empresa
        join public.fin_moneda m on m.id=e.id_fin_moneda
        join rrhh.repse_centro c on c.id_repse_expediente=e.id
        join rrhh.repse_asignacion a on a.id_repse_centro=c.id
        join public.rh_empleado h on h.id=a.id_rh_empleado
        join rrhh.repse_servicio s on s.id_repse_asignacion=a.id
        left join public.conf_registro_patronal rp on rp.id=a.id_conf_registro_patronal
        left join lateral (select case when count(*)=1 then min(concat_ws(' ',d.calle,d.num_ext,d.num_int,d.colonia,d.localidad,d.cp)) end domicilio_fiscal
            from public.cliente_domicilio d where d.id_cliente=cl.id and d.fiscal is true) fiscal on true
        left join lateral (select r.id,r.sdi_fijo+r.sdi_variable sbc from public.rh_salario r
            where r.id_rh_empleado=h.id order by r.fecha_inicial desc limit 1) sal on true
        where e.id=p_id and s.revisado and not s.anulado and s.fecha between p_desde and p_hasta
        order by s.fecha,h.nombre,h.id,s.id
    ) x;
    return coalesce(r,'[]'::jsonb);
end;
$$;
commit;
