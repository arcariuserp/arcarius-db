/*
Funcion para obtener el detalle de los documentos de compra
Generacion de detalle para los documentos de compra. Estos detalles podran varias en la cantidad
de columnas a mostrar dependiendo del tipo de documento. Esto abre la posibilidad de mostrar mas informacion
con base en el tipo de documento y se podrá personalizar con base en las necesidades del cliente.
*/

create or replace function inventario.get_detalle_v11(numerocompra bigint, micursor refcursor) returns refcursor
	language plpgsql
as $$
declare
    _id_doc_tipo bigint = -1;
	Texto text;
	Columnas text;
	Registro record;
	Etiquetas int := 0;
begin
    --==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2024-06-28
	-- Observaciones: Generacion de detalle para los documentos de compra. Estos detalles podran varias en la cantidad
	-- de columnas a mostrar dependiendo del tipo de documento. Esto abre la posibilidad de mostrar mas informacion
	-- con base en el tipo de documento y se podrá personalizar con base en las necesidades del cliente.
	--==================================================================================================================
	-- Identificacion del tipo de documento
	--==================================================================================================================
	select
	    id_doc_tipo
	    into _id_doc_tipo
	from doc_compra_encabezado
	where id = numerocompra;
	if _id_doc_tipo in(1012) then
	    --==============================================================================================================
        -- 1012	Entrada Almacen
        --==============================================================================================================
            -- Creamos las columna que devolveremos a partir de los atributos y divisiones
            --==========================================================================================================
            Texto := '';
            Columnas := '';
            --==========================================================================================================
            -- Revisamos si hay etiquetas para colocar la columna
            --==========================================================================================================
            select count(doc_compra_detalle_etiqueta.id)
            from doc_compra_detalle_etiqueta
                inner join doc_compra_detalle
                    on doc_compra_detalle.id = doc_compra_detalle_etiqueta.id_doc_compra_detalle
                    and doc_compra_detalle.id_doc_compra_encabezado = NumeroCompra
            into Etiquetas;
            --==================================================================================================================
            -- Creamos la tabla temporal para almacenar la informacion generada
            --==================================================================================================================
            if(Etiquetas > 0) then
                create temporary table if not exists doc_compra_detalle_temp3(
                    "Id" bigint,
                    "Id2" bigint,
                    "Etiqueta" varchar,
                    "Codigo" varchar,
                    "Cantidad" numeric,
                    "Unidad" varchar,
                    "Descripcion" varchar,
                    "Observaciones" varchar,
                    "Proyecto" varchar,
                    "Costo" numeric,
                    "Descuento" numeric,
                    "Importe" numeric
                )
                on commit drop;
            else
                create temporary table if not exists doc_compra_detalle_temp3(
                    "Id" bigint,
                    "Id2" bigint,
                    "Codigo" varchar,
                    "Cantidad" numeric,
                    "Unidad" varchar,
                    "Descripcion" varchar,
                    "Observaciones" varchar,
                    "Proyecto" varchar,
                    "Costo" numeric,
                    "Descuento" numeric,
                    "Importe" numeric
                )
                on commit drop;
            end if;
            --==================================================================================================================
            for Registro in
                select
                    *,
                    case when id_doc_compra_detalle = lag(id_doc_compra_detalle) over(order by datos.id_doc_compra_detalle, datos.orden) then
                        false
                    else
                        true
                    end Principales,
                    case when id_doc_compra_detalle = lead(id_doc_compra_detalle) over(order by datos.id_doc_compra_detalle, datos.orden) then
                        false
                    else
                        true
                    end insertar
                from (
                    select
                        doc_compra_detalle.id id_doc_compra_detalle,
                        null id_inv_atributo,
                        null::varchar descripcion,
                        '0'::varchar orden,
                        coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
                        doc_compra_detalle.cantidad,
                        doc_compra_detalle.codigo,
                        producto_unidad_equivale_detalle.descripcion as unidad,
                        coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion2,
                        doc_compra_detalle.observaciones,
                        doc_compra_detalle.fecha_entrega,
                        trim(crm_proyecto.descripcion || coalesce(': ' || crm_proyecto_tarea.descripcion, '')) proyecto,
                        doc_compra_detalle.precio,
                        doc_compra_detalle.descuento,
                        doc_compra_detalle.importe,
                        replace(coalesce(doc_compra_detalle_atributo.texto, doc_compra_detalle_atributo.valor::varchar)::varchar, '''', '''''') as valor
                    from doc_compra_detalle
                        inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
                        inner join producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = coalesce(doc_compra_detalle.id_producto_unidad_equivale_detalle, inv_producto.id_producto_unidad_equivale_detalle_entrada)
                        left join doc_compra_detalle_atributo on doc_compra_detalle_atributo.id_doc_compra_detalle = doc_compra_detalle.id
                        left join doc_compra_detalle_division on doc_compra_detalle_division.id_doc_compra_detalle = doc_compra_detalle.id
                        left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
                        left join crm_proyecto_tarea
                            on crm_proyecto_tarea.id_crm_proyecto = crm_proyecto.id
                            and crm_proyecto_tarea.id = doc_compra_detalle.id_crm_proyecto_tarea
                        left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
                    where
                        doc_compra_detalle.costo_tipo = 1
                        and doc_compra_detalle_atributo.id is null
                        and doc_compra_detalle_division.id is null
                        and id_doc_compra_encabezado = NumeroCompra
                    union all
                    select
                        atributos_datos.id_doc_compra_detalle,
                        inv_atributo.id,
                        inv_atributo.descripcion,
                        inv_atributo.orden,
                        atributos_datos.etiqueta,
                        atributos_datos.cantidad,
                        atributos_datos.codigo,
                        atributos_datos.unidad,
                        atributos_datos.descripcion descripcion2,
                        atributos_datos.observaciones,
                        atributos_datos.fecha_entrega,
                        atributos_datos.proyecto,
                        atributos_datos.precio,
                        atributos_datos.descuento,
                        atributos_datos.importe,
                        atributos_datos.valor
                    from inv_atributo
                        left join (
                            select
                                doc_compra_detalle.id id_doc_compra_detalle,
                                doc_compra_detalle_atributo.id_inv_atributo,
                                null::bigint id_inv_division,
                                coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
                                doc_compra_detalle.cantidad,
                                doc_compra_detalle.codigo,
                                producto_unidad_equivale_detalle.descripcion as unidad,
                                coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
                                doc_compra_detalle.observaciones,
                                doc_compra_detalle.fecha_entrega,
                                trim(crm_proyecto.descripcion || coalesce(': ' || crm_proyecto_tarea.descripcion, '')) proyecto,
                                doc_compra_detalle.precio,
                                doc_compra_detalle.importe,
                                doc_compra_detalle.descuento,
                                replace(coalesce(doc_compra_detalle_atributo.texto, doc_compra_detalle_atributo.valor::varchar)::varchar, '''', '''''') as valor
                            from doc_compra_detalle
                                inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
                                inner join producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = coalesce(doc_compra_detalle.id_producto_unidad_equivale_detalle, inv_producto.id_producto_unidad_equivale_detalle_entrada)
                                inner join doc_compra_detalle_atributo on doc_compra_detalle_atributo.id_doc_compra_detalle = doc_compra_detalle.id
                                left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
                                left join crm_proyecto_tarea
                                    on crm_proyecto_tarea.id_crm_proyecto = crm_proyecto.id
                                    and crm_proyecto_tarea.id = doc_compra_detalle.id_crm_proyecto_tarea
                                left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
                            where
                                doc_compra_detalle.costo_tipo = 1
                                and id_doc_compra_encabezado = NumeroCompra
                        ) atributos_datos on atributos_datos.id_inv_atributo = inv_atributo.id
                    union all
                    select
                        division_datos.id_doc_compra_detalle,
                        inv_division.id,
                        inv_division.descripcion,
                        inv_division.orden,
                        division_datos.etiqueta,
                        division_datos.cantidad,
                        division_datos.codigo,
                        division_datos.unidad,
                        division_datos.descripcion descripcion2,
                        division_datos.observaciones,
                        division_datos.fecha_entrega,
                        division_datos.proyecto,
                        division_datos.precio,
                        division_datos.descuento,
                        division_datos.importe,
                        division_datos.valor
                    from inv_division
                        left join (
                            select
                                doc_compra_detalle.id id_doc_compra_detalle,
                                null::bigint id_inv_atributo,
                                inv_division_catalogo.id_inv_division,
                                coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
                                doc_compra_detalle.cantidad,
                                doc_compra_detalle.codigo,
                                producto_unidad_equivale_detalle.descripcion as unidad,
                                coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
                                doc_compra_detalle.observaciones,
                                doc_compra_detalle.fecha_entrega,
                                trim(crm_proyecto.descripcion || coalesce(': ' || crm_proyecto_tarea.descripcion, '')) proyecto,
                                doc_compra_detalle.precio,
                                doc_compra_detalle.importe,
                                doc_compra_detalle.descuento,
                                inv_division_catalogo.descripcion as valor
                            from doc_compra_detalle
                                inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
                                inner join producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = coalesce(doc_compra_detalle.id_producto_unidad_equivale_detalle, inv_producto.id_producto_unidad_equivale_detalle_entrada)
                                inner join doc_compra_detalle_division on doc_compra_detalle_division.id_doc_compra_detalle = doc_compra_detalle.id
                                inner join inv_division_catalogo on inv_division_catalogo.id = doc_compra_detalle_division.id_inv_division_catalogo
                                left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
                                left join crm_proyecto_tarea
                                    on crm_proyecto_tarea.id_crm_proyecto = crm_proyecto.id
                                    and crm_proyecto_tarea.id = doc_compra_detalle.id_crm_proyecto_tarea
                                left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
                            where
                                doc_compra_detalle.costo_tipo = 1
                                and id_doc_compra_encabezado = NumeroCompra
                        ) division_datos on division_datos.id_inv_division = inv_division.id
                    union all
                    select
                        doc_compra_detalle.id id_doc_compra_detalle,
                        null::bigint id_inv_caracteristica,
                        'Caracteristica' descripcion,
                        string_agg(inv_caracteristica.codigo, ',') orden,
                        coalesce(doc_compra_detalle_etiqueta.descripcion, '') etiqueta,
                        doc_compra_detalle.cantidad,
                        doc_compra_detalle.codigo,
                        producto_unidad_equivale_detalle.descripcion as unidad,
                        coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
                        doc_compra_detalle.observaciones,
                        doc_compra_detalle.fecha_entrega,
                        trim(crm_proyecto.descripcion || coalesce(': ' || crm_proyecto_tarea.descripcion, '')) proyecto,
                        doc_compra_detalle.precio,
                        doc_compra_detalle.descuento,
                        doc_compra_detalle.importe,
                        string_agg(inv_caracteristica.codigo, ',') as valor
                    from doc_compra_detalle
                        inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
                        inner join producto_unidad_equivale_detalle on producto_unidad_equivale_detalle.id = coalesce(doc_compra_detalle.id_producto_unidad_equivale_detalle, inv_producto.id_producto_unidad_equivale_detalle_entrada)
                        inner join doc_compra_detalle_caracteristica on doc_compra_detalle_caracteristica.id_doc_compra_detalle = doc_compra_detalle.id
                        inner join inv_caracteristica on inv_caracteristica.id = doc_compra_detalle_caracteristica.id_inv_caracteristica
                        left join crm_proyecto on crm_proyecto.id = doc_compra_detalle.id_crm_proyecto
                        left join crm_proyecto_tarea
                            on crm_proyecto_tarea.id_crm_proyecto = crm_proyecto.id
                            and crm_proyecto_tarea.id = doc_compra_detalle.id_crm_proyecto_tarea
                        left join doc_compra_detalle_etiqueta on doc_compra_detalle_etiqueta.id_doc_compra_detalle = doc_compra_detalle.id
                    where
                        doc_compra_detalle.costo_tipo = 1
                        and id_doc_compra_encabezado = NumeroCompra
                    group by
                        doc_compra_detalle.id,
                        inv_producto.id,
                        crm_proyecto.id,
                        doc_compra_detalle_etiqueta.id,
                        crm_proyecto_tarea.descripcion,
                        producto_unidad_equivale_detalle.descripcion
                    ) as datos
                where
                    datos.descripcion2 is not null
                order by
                    datos.id_doc_compra_detalle,
                    datos.orden
            loop
                if Registro.Principales then
                    Texto :=
                        Texto
                        || ',' || quote_nullable(Registro.id_doc_compra_detalle) || ' as "Id"'
                        || ',-1 as "Id2"'
                        || case
                            when Etiquetas > 0 then
                                ',' || quote_nullable('{etiqueta}' || Registro.etiqueta) || ' as "Etiqueta"'
                            else
                                ''
                           end
                        || ',' || quote_nullable(Registro.codigo) || ' as "Codigo"'
                        || ',' || quote_nullable(Registro.cantidad) || '::numeric as "Cantidad"'
                        || ',' || quote_nullable(Registro.unidad) || ' as "Unidad"'
                        || ',' || quote_nullable(Registro.descripcion2) || ' as "Descripcion"'
                        || ',' || quote_nullable(coalesce(Registro.observaciones, '')) || ' as "Observaciones"'
                        || ',' || quote_nullable(coalesce(Registro.proyecto, '')) || ' as "Proyecto"'
                        || ',' || quote_nullable(Registro.precio) || '::numeric as "Costo"'
                        || ',' || quote_nullable(Registro.descuento) || '::numeric as "Descuento"'
                        || ',' || quote_nullable(Registro.importe) || '::numeric as "Importe"';
                    if Etiquetas > 0 then
                        Columnas := Columnas || ',"Id", "Id2", "Etiqueta", "Codigo", "Cantidad", "Unidad", "Descripcion", "Observaciones", "Proyecto", "Costo", "Descuento", "Importe"';
                    else
                        Columnas := Columnas || ',"Id", "Id2", "Codigo", "Cantidad", "Unidad", "Descripcion", "Observaciones", "Proyecto", "Costo", "Descuento", "Importe"';
                    end if;
                    if Registro.descripcion is not null then
                        Texto := Texto || ',''' || Registro.valor || ''' as "' || Registro.descripcion || '"';
                        Columnas := Columnas || ', "' || Registro.descripcion || '"';
                        execute format('alter table doc_compra_detalle_temp3 add column if not exists %I varchar', Registro.descripcion);
                    end if;
                else
                    if Registro.descripcion is not null then
                        Texto := Texto || ',''' || Registro.valor || ''' as "' || Registro.descripcion || '"';
                        Columnas := Columnas || ',"' || Registro.descripcion || '"';
                        execute format('alter table doc_compra_detalle_temp3 add column if not exists %I varchar', Registro.descripcion);
                    end if;
                end if;
                if Registro.insertar then
                    execute 'insert into doc_compra_detalle_temp3(' || substring(Columnas, 2) || ') select ' || substring(Texto, 2);
                    Texto := '';
                    Columnas := '';
                end if;
            end loop;
            ---=================================================================================================================
            -- Los Conceptos que se utilizan para proporcionar descripciones adicionales al producto
            ---=================================================================================================================
            if Etiquetas > 0 then
                insert into doc_compra_detalle_temp3("Id", "Id2", "Etiqueta", "Codigo", "Cantidad", "Unidad", "Descripcion", "Observaciones", "Proyecto", "Costo", "Descuento", "Importe")
                    select
                        doc_compra_detalle_concepto.id_doc_compra_detalle,
                        doc_compra_detalle_concepto.id,
                        '',
                        '',
                        0.00,
                        '',
                        '[comentario]' || doc_compra_detalle_concepto.descripcion,
                        '',
                        '',
                        0.00,
                        0.00,
                        doc_compra_detalle_concepto.importe
                    from doc_compra_detalle_concepto
                        inner join doc_compra_detalle
                            on doc_compra_detalle.id = doc_compra_detalle_concepto.id_doc_compra_detalle
                            and doc_compra_detalle.id_doc_compra_encabezado = NumeroCompra
                        inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto;
            else
                insert into doc_compra_detalle_temp3("Id", "Id2", "Codigo", "Cantidad", "Unidad", "Descripcion", "Observaciones", "Proyecto", "Costo", "Descuento", "Importe")
                    select
                        doc_compra_detalle_concepto.id_doc_compra_detalle,
                        doc_compra_detalle_concepto.id,
                        '',
                        0.00,
                        '',
                        '[comentario]' || doc_compra_detalle_concepto.descripcion,
                        '',
                        '',
                        0.00,
                        0.00,
                        doc_compra_detalle_concepto.importe
                    from doc_compra_detalle_concepto
                        inner join doc_compra_detalle
                            on doc_compra_detalle.id = doc_compra_detalle_concepto.id_doc_compra_detalle
                            and doc_compra_detalle.id_doc_compra_encabezado = NumeroCompra
                        inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto;
            end if;
            --==========================================================================================================
            -- Consultamos la tabla temproral y asignamos los datos al cursor
            --==========================================================================================================
            open MiCursor for execute 'select * from doc_compra_detalle_temp3 order by "Id", "Id2"';
    end if;
    --==================================================================================================================
    -- 1013	Salida Almacen
    --==================================================================================================================
    if _id_doc_tipo in(1013) then
        open MiCursor for
            select
                doc_compra_detalle.id id_doc_compra_detalle,
                -1 as Id2,
                doc_compra_detalle.cantidad,
                doc_compra_detalle.codigo,
                coalesce(doc_compra_detalle.descripcion, inv_producto.descripcion) descripcion,
                coalesce(doc_compra_detalle.observaciones, '') as observaciones,
                doc_compra_detalle.precio as costo,
                doc_compra_detalle.descuento,
                doc_compra_detalle.importe
            from doc_compra_detalle
                inner join inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
            where
                doc_compra_detalle.costo_tipo = 1
                and id_doc_compra_encabezado = NumeroCompra
            order by
                doc_compra_detalle.id;
    end if;
	--==================================================================================================================
	-- Regresamos el cursor
	--==================================================================================================================
	return MiCursor;
end;
$$;