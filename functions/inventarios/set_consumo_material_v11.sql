/*
funcion inventario.set_consumo_material_v11
Objetivo: disminuir existencias de inventario por consumo de materiales de produccion, con control de series, lotes, pedimentos y fechas de control.
*/

create or replace function inventario.set_consumo_material_v11(p_id_rh_empleado bigint, p_id_doc_compra_encabezado bigint) returns jsonb
    language plpgsql
as $$
declare
    Documento record;
    registro record;
    v_capa record;
    v_stock record;
    v_stock_despues record;
    v_saldo_origen numeric;
    v_cantidad_pendiente numeric;
    v_cantidad_salida numeric;
begin
    --==================================================================================================================
    -- Fecha: 2025-02-14
    -- Nombre: Jose Angeles
    -- Observaciones: Proceso para realizar la disminucion de existencias por consumo de materiales de produccion
    --==================================================================================================================
    -- Lock transaccional por documento
    PERFORM pg_advisory_xact_lock(p_id_doc_compra_encabezado);
    --==================================================================================================================
        select
            doc_compra_estatus.id as id_doc_compra_estatus,
            doc_estatus_tipo.disminuye,
            doc_estatus_tipo.id_inv_almacen_sale
        from public.doc_estatus_tipo
            inner join public.doc_compra_encabezado
                on doc_compra_encabezado.id_doc_tipo = doc_estatus_tipo.id_doc_tipo
                and doc_compra_encabezado.id_doc_estatus = doc_estatus_tipo.id_doc_estatus
            inner join public.doc_compra_estatus
                on doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
                and doc_compra_estatus.id_doc_estatus = doc_estatus_tipo.id_doc_estatus
        where
            doc_compra_encabezado.id = p_id_doc_compra_encabezado
            and doc_compra_encabezado.afecta_stock = true
        into Documento;
        if Documento.id_doc_compra_estatus is null then
            raise exception SQLSTATE 'E0002'
                using
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">No se puede procesar el consumo %s porque falta su configuración de inventario.</p>',
                        p_id_doc_compra_encabezado
                    ),
                    detail = 'No se encontró un estatus de compra configurado para afectar existencias.',
                    hint = 'Verifica el estatus del documento y que tenga activada la opción de afectar inventario.';
        end if;
        if Documento.disminuye is false then
          raise exception SQLSTATE 'E0002'
              using
                  message = format(
                      '<p style="font-size: 12px; font-weight:bold">Este movimiento no está configurado para disminuir existencias.</p>'
                  ),
                  detail = format('Documento de consumo=%s; disminuye=false.', p_id_doc_compra_encabezado),
                  hint = 'Revisa la configuración del tipo de documento y su estatus.';
       end if;
       if Documento.id_inv_almacen_sale is null then
          raise exception SQLSTATE 'E0002'
              using
                  message = format(
                      '<p style="font-size: 12px; font-weight:bold">No hay un almacén de salida asignado a este consumo.</p>'
                  ),
                  detail = format('Documento de consumo=%s; id_inv_almacen_sale es NULL.',
                                  p_id_doc_compra_encabezado),
                  hint = 'Configura el almacén de salida del movimiento antes de procesar el consumo.';
       end if;
        --======================================================================================================
        -- Registro de las entradas al almacen correspondiente
        --======================================================================================================
        for registro in
            select
                doc_compra_detalle.id as id_doc_compra_detalle,
                doc_compra_detalle.id_inv_producto,
                coalesce(doc_compra_detalle_propiedad_salida.cantidad, doc_compra_detalle.cantidad) as cantidad,
                (
                    inv_producto.ctrl_serie
                    or inv_producto.ctrl_lote
                    or inv_producto.ctrl_pedimento
                    or inv_producto.ctrl_fecha_pedimento
                    or inv_producto.ctrl_fecha_caducidad
                    or inv_producto.ctrl_fecha_fabricacion
                ) as control,
                stock_sale.id as id_inv_stock_salida,
                stock_sale.valuacion_ml,
                stock_sale.valuacion_me,
                stock_sale.existencia,
                doc_compra_detalle_propiedad_salida.id as id_doc_compra_detalle_propiedad_salida
            from public.doc_compra_detalle
                inner join public.doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado
                inner join public.inv_producto on inv_producto.id = doc_compra_detalle.id_inv_producto
                inner join public.doc_estatus_tipo
                    on doc_estatus_tipo.id_doc_tipo = doc_compra_encabezado.id_doc_tipo
                    and doc_estatus_tipo.id_doc_estatus = doc_compra_encabezado.id_doc_estatus
                inner join public.doc_compra_estatus
                    on doc_compra_estatus.id_doc_compra_encabezado = doc_compra_encabezado.id
                    and doc_compra_estatus.id_doc_estatus = doc_estatus_tipo.id_doc_estatus
                inner join public.inv_stock as stock_sale
                    on stock_sale.id_inv_producto = inv_producto.id
                    and stock_sale.id_inv_almacen = doc_estatus_tipo.id_inv_almacen_sale
                inner join public.doc_compra_detalle_propiedad_salida
                    on doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = doc_compra_detalle.id
            where
                doc_compra_detalle.id_doc_compra_encabezado = p_id_doc_compra_encabezado
                and doc_compra_encabezado.afecta_stock = true
        loop
            if (registro.control) then
                if(
                    coalesce((select
                        doc_compra_detalle.cantidad != sum(coalesce(doc_compra_detalle_propiedad_salida.cantidad, 0))
                    from public.doc_compra_detalle
                        left join public.doc_compra_detalle_propiedad_salida on doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = doc_compra_detalle.id
                    where
                        doc_compra_detalle.id = registro.id_doc_compra_detalle
                    group by doc_compra_detalle.id), true)
                ) then
                    raise exception SQLSTATE 'E0002'
                        using
                            message = format(
                                '<p style="font-size: 12px; font-weight:bold">Los números de control de la partida %s no coinciden con la cantidad solicitada.</p>',
                                registro.id_doc_compra_detalle
                            ),
                            detail = 'La suma de cantidades de las propiedades de salida es distinta de la cantidad del detalle.',
                            hint = 'Revisa las series, lotes o pedimentos capturados y completa la cantidad faltante.';
                end if;
            end if;
            WITH base AS (
                SELECT
                    inv_stock_auxiliar.id,
                    inv_stock_auxiliar.id_inv_stock,
                    inv_stock_auxiliar.id_inv_producto,
                    inv_stock_auxiliar.id_inv_ubicacion,
                    inv_stock_auxiliar.id_crm_proyecto,
                    inv_stock_auxiliar.costo_ml,
                    inv_stock_auxiliar.costo_me,
                    inv_stock_auxiliar.id_fin_moneda,
                    inv_stock_auxiliar.tc,
                    inv_stock_auxiliar.saldo,
                    inv_stock_auxiliar.ctrl_serie,
                    inv_stock_auxiliar.ctrl_pedimento,
                    inv_stock_auxiliar.ctrl_lote,
                    inv_stock_auxiliar.ctrl_fecha_fabricacion,
                    inv_stock_auxiliar.ctrl_fecha_caducidad,
                    inv_stock_auxiliar.ctrl_fecha_pedimento,
                    -- Acumulado FIFO de saldo disponible
                    sum(inv_stock_auxiliar.saldo) OVER (ORDER BY inv_stock_auxiliar.id) AS saldo_acum,
                    inv_stock.valuacion_ml,
                    inv_stock.valuacion_me,
                    inv_stock.existencia
                FROM public.inv_stock_auxiliar
                    inner join public.doc_compra_detalle_propiedad_salida
                        ON doc_compra_detalle_propiedad_salida.id_inv_stock_auxiliar = inv_stock_auxiliar.id
                        and doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = registro.id_doc_compra_detalle
                        and doc_compra_detalle_propiedad_salida.id = registro.id_doc_compra_detalle_propiedad_salida
                    INNER JOIN public.inv_stock on inv_stock.id = inv_stock_auxiliar.id_inv_stock
                WHERE
                    inv_stock_auxiliar.id_inv_producto = registro.id_inv_producto
                    and inv_stock_auxiliar.id_inv_almacen = Documento.id_inv_almacen_sale
                    AND inv_stock_auxiliar.saldo > 0
            )
            , base2 AS (
                SELECT
                    base.*,
                    lag(base.saldo_acum, 1, 0) OVER (ORDER BY base.id) AS saldo_acum_prev
                FROM base
            )
            , consumo AS (
                -- Calculamos cuánto se toma de cada renglón de inventario (FIFO)
                SELECT
                    base2.id,
                    base2.id_inv_stock,
                    base2.id_inv_producto,
                    base2.id_inv_ubicacion,
                    base2.id_crm_proyecto,
                    base2.costo_ml,
                    base2.costo_me,
                    base2.id_fin_moneda,
                    base2.tc,
                    base2.ctrl_serie,
                    base2.ctrl_pedimento,
                    base2.ctrl_lote,
                    base2.ctrl_fecha_fabricacion,
                    base2.ctrl_fecha_caducidad,
                    base2.ctrl_fecha_pedimento,
                    CASE
                        WHEN registro.cantidad <= base2.saldo_acum_prev THEN 0
                        WHEN registro.cantidad >= base2.saldo_acum THEN base2.saldo
                        ELSE registro.cantidad - base2.saldo_acum_prev
                    END AS cantidad,
                    base2.valuacion_ml,
                    base2.valuacion_me,
                    base2.existencia
                FROM base2
                WHERE registro.cantidad > base2.saldo_acum_prev
            )
            , salidas AS (
                -- Renglones efectivos de salida, con acumulados para valuación y existencia
                SELECT
                    consumo.id,
                    consumo.id_inv_stock,
                    consumo.id_inv_producto,
                    consumo.id_inv_ubicacion,
                    consumo.id_crm_proyecto,
                    consumo.costo_ml,
                    consumo.costo_me,
                    consumo.id_fin_moneda,
                    consumo.tc,
                    consumo.ctrl_serie,
                    consumo.ctrl_pedimento,
                    consumo.ctrl_lote,
                    consumo.ctrl_fecha_fabricacion,
                    consumo.ctrl_fecha_caducidad,
                    consumo.ctrl_fecha_pedimento,
                    consumo.cantidad,
                    sum(consumo.cantidad) OVER (ORDER BY consumo.id) AS cantidad_acum,
                    sum(consumo.cantidad * consumo.costo_ml) OVER (ORDER BY consumo.id) AS costo_acum_ml,
                    sum(consumo.cantidad * consumo.costo_me) OVER (ORDER BY consumo.id) AS costo_acum_me,
                    consumo.valuacion_ml,
                    consumo.valuacion_me,
                    consumo.existencia
                FROM consumo
                WHERE consumo.cantidad > 0
            )
            insert into public.inv_stock_auxiliar(
                id_inv_stock_auxiliar,
                id_inv_stock, id_inv_producto, id_inv_almacen, id_inv_ubicacion, id_crm_proyecto,
                id_doc_compra_detalle, id_doc_compra_estatus,
                costo_ml, costo_me, id_fin_moneda, tc, valuacion_ml, valuacion_me,
                entra, sale, existencia, saldo,
                ctrl_lote, ctrl_serie, ctrl_pedimento,
                ctrl_fecha_caducidad, ctrl_fecha_fabricacion, ctrl_fecha_pedimento
            )
            SELECT
                salidas.id,                    -- id_inv_stock_auxiliar origen (para trazar el FIFO)
                salidas.id_inv_stock,                           -- id_inv_stock
                salidas.id_inv_producto,                        -- id_inv_producto
                Documento.id_inv_almacen_sale,     -- id_inv_almacen
                salidas.id_inv_ubicacion,
                salidas.id_crm_proyecto,
                registro.id_doc_compra_detalle,                 -- id_doc_compra_detalle
                Documento.id_doc_compra_estatus,                -- id_doc_compra_estatus
                salidas.costo_ml,                               -- costo_ml aplicado a este renglón
                salidas.costo_me,                               -- costo_me aplicado a este renglón
                salidas.id_fin_moneda,                          -- id_fin_moneda
                salidas.tc,                                     -- tc
                salidas.valuacion_ml - salidas.costo_acum_ml,         -- valuacion_ml
                salidas.valuacion_me - salidas.costo_acum_me,         -- valuacion_me
                0.00,                                           -- entra (salida de inventario)
                salidas.cantidad,                               -- sale (en unidad de inventario)
                existencias.existencia - salidas.cantidad_acum,   -- existencia después de esta salida
                0.00,                                           -- saldo (no lo usamos aquí, lo dejamos en 0)
                salidas.ctrl_lote,
                salidas.ctrl_serie,
                salidas.ctrl_pedimento,
                salidas.ctrl_fecha_caducidad,
                salidas.ctrl_fecha_fabricacion,
                salidas.ctrl_fecha_pedimento
            FROM salidas
                join lateral (
                    select existencia from inv_stock where id = salidas.id_inv_stock
                ) as existencias on true;
        end loop;
    --==================================================================================================================
    -- Ruta adicional para productos SIN filas en doc_compra_detalle_propiedad_salida.
    -- El recorrido anterior permanece intacto: conserva la seleccion explicita
    -- de capas para series, lotes, pedimentos y demas controles.
    --
    -- Para un producto sin propiedades capturadas, se consume la cantidad del
    -- detalle directamente de las capas SIN numeros de control, en orden FIFO.
    -- Pueden intervenir varias capas e incluso ubicaciones del mismo almacen;
    -- cada salida conserva su ubicacion y su costo de origen.
    --==================================================================================================================
    for registro in
        select
            doc_compra_detalle.id as id_doc_compra_detalle,
            doc_compra_detalle.id_inv_producto,
            doc_compra_detalle.cantidad,
            inv_producto.descripcion,
            (
                coalesce(inv_producto.ctrl_serie, false)
                or coalesce(inv_producto.ctrl_lote, false)
                or coalesce(inv_producto.ctrl_pedimento, false)
                or coalesce(inv_producto.ctrl_fecha_pedimento, false)
                or coalesce(inv_producto.ctrl_fecha_caducidad, false)
                or coalesce(inv_producto.ctrl_fecha_fabricacion, false)
            ) as control
        from public.doc_compra_detalle
            inner join public.inv_producto
                on inv_producto.id = doc_compra_detalle.id_inv_producto
                and inv_producto.id_inv_producto_tipo = 1
        where
            doc_compra_detalle.id_doc_compra_encabezado = p_id_doc_compra_encabezado
            and not exists (
                select 1
                from public.doc_compra_detalle_propiedad_salida
                where doc_compra_detalle_propiedad_salida.id_doc_compra_detalle = doc_compra_detalle.id
            )
        order by doc_compra_detalle.id
    loop
        -- No intentar FIFO generico cuando el producto exige numeros de control.
        if registro.control then
            raise exception SQLSTATE 'E0002'
                using
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">El producto %s necesita que captures sus números de control antes de consumirlo.</p>',
                        registro.descripcion
                    ),
                    detail = format(
                        'La partida %s requiere serie, lote, pedimento o fechas de control; no tiene filas en doc_compra_detalle_propiedad_salida.',
                        registro.id_doc_compra_detalle
                    ),
                    hint = 'Captura los datos de control del producto y vuelve a procesar el documento.';
        end if;

        if registro.cantidad is null or registro.cantidad <= 0 then
            raise exception SQLSTATE 'E0002'
                using
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">La cantidad del producto %s debe ser mayor que cero.</p>',
                        registro.descripcion
                    ),
                    detail = format('Partida %s; cantidad=%s.', registro.id_doc_compra_detalle,
                                    coalesce(registro.cantidad::text, 'sin capturar')),
                    hint = 'Corrige la cantidad del producto antes de registrar el consumo.';
        end if;

        -- Un reintento nunca debe descontar dos veces la misma partida.
        if exists (
            select 1
            from public.inv_stock_auxiliar
            where inv_stock_auxiliar.id_doc_compra_detalle = registro.id_doc_compra_detalle
              and inv_stock_auxiliar.sale > 0
        ) then
            raise exception SQLSTATE 'E0002'
                using
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">El consumo del producto %s ya tiene movimientos de salida.</p>',
                        registro.descripcion
                    ),
                    detail = format('La partida %s ya está relacionada con salidas en inv_stock_auxiliar.',
                                    registro.id_doc_compra_detalle),
                    hint = 'Revisa el historial de inventario de la partida antes de volver a procesarla.';
        end if;

        v_cantidad_pendiente := registro.cantidad;

        -- Bloqueamos las capas disponibles. Tras cada INSERT leemos de nuevo
        -- inv_stock, porque el trigger modifica los saldos entre iteraciones.
        for v_capa in
            select
                inv_stock_auxiliar.id,
                inv_stock_auxiliar.id_inv_stock,
                inv_stock_auxiliar.id_inv_producto,
                inv_stock_auxiliar.id_inv_almacen,
                inv_stock_auxiliar.id_inv_ubicacion,
                inv_stock_auxiliar.id_crm_proyecto,
                inv_stock_auxiliar.costo_ml,
                inv_stock_auxiliar.costo_me,
                inv_stock_auxiliar.id_fin_moneda,
                inv_stock_auxiliar.tc,
                inv_stock_auxiliar.saldo,
                inv_stock_auxiliar.ctrl_lote,
                inv_stock_auxiliar.ctrl_serie,
                inv_stock_auxiliar.ctrl_pedimento,
                inv_stock_auxiliar.ctrl_fecha_caducidad,
                inv_stock_auxiliar.ctrl_fecha_fabricacion,
                inv_stock_auxiliar.ctrl_fecha_pedimento
            from public.inv_stock_auxiliar
                inner join public.inv_stock
                    on inv_stock.id = inv_stock_auxiliar.id_inv_stock
            where
                inv_stock_auxiliar.id_inv_producto = registro.id_inv_producto
                and inv_stock_auxiliar.id_inv_almacen = Documento.id_inv_almacen_sale
                and inv_stock_auxiliar.saldo > 0
                and coalesce(inv_stock_auxiliar.ctrl_serie, '') = ''
                and coalesce(inv_stock_auxiliar.ctrl_lote, '') = ''
                and coalesce(inv_stock_auxiliar.ctrl_pedimento, '') = ''
                and coalesce(inv_stock_auxiliar.ctrl_fecha_caducidad, date '1900-01-01') = date '1900-01-01'
                and coalesce(inv_stock_auxiliar.ctrl_fecha_fabricacion, date '1900-01-01') = date '1900-01-01'
                and coalesce(inv_stock_auxiliar.ctrl_fecha_pedimento, date '1900-01-01') = date '1900-01-01'
            order by inv_stock_auxiliar.id
            for update of inv_stock_auxiliar
        loop
            select
                inv_stock.existencia,
                inv_stock.valuacion_ml,
                inv_stock.valuacion_me
            into v_stock
            from public.inv_stock
            where inv_stock.id = v_capa.id_inv_stock
            for update;

            -- La cantidad tomada no puede superar ni la capa ni el resumen.
            v_cantidad_salida := least(
                v_cantidad_pendiente,
                v_capa.saldo,
                greatest(coalesce(v_stock.existencia, 0), 0)
            );

            if v_cantidad_salida <= 0 then
                continue;
            end if;

            insert into public.inv_stock_auxiliar (
                id_inv_stock_auxiliar,
                id_inv_stock,
                id_inv_producto,
                id_inv_almacen,
                id_inv_ubicacion,
                id_crm_proyecto,
                id_doc_compra_detalle,
                id_doc_compra_estatus,
                costo_ml,
                costo_me,
                id_fin_moneda,
                tc,
                valuacion_ml,
                valuacion_me,
                entra,
                sale,
                existencia,
                saldo,
                ctrl_lote,
                ctrl_serie,
                ctrl_pedimento,
                ctrl_fecha_caducidad,
                ctrl_fecha_fabricacion,
                ctrl_fecha_pedimento
            ) values (
                v_capa.id,
                v_capa.id_inv_stock,
                v_capa.id_inv_producto,
                v_capa.id_inv_almacen,
                v_capa.id_inv_ubicacion,
                v_capa.id_crm_proyecto,
                registro.id_doc_compra_detalle,
                Documento.id_doc_compra_estatus,
                v_capa.costo_ml,
                v_capa.costo_me,
                v_capa.id_fin_moneda,
                v_capa.tc,
                v_stock.valuacion_ml - v_cantidad_salida * v_capa.costo_ml,
                v_stock.valuacion_me - v_cantidad_salida * v_capa.costo_me,
                0,
                v_cantidad_salida,
                v_stock.existencia - v_cantidad_salida,
                0,
                v_capa.ctrl_lote,
                v_capa.ctrl_serie,
                v_capa.ctrl_pedimento,
                v_capa.ctrl_fecha_caducidad,
                v_capa.ctrl_fecha_fabricacion,
                v_capa.ctrl_fecha_pedimento
            );

            -- Confirmar que el kardex no quedo desacoplado de las existencias
            -- y que se desconto la misma capa FIFO que origino la salida.
            select inv_stock.existencia
            into v_stock_despues
            from public.inv_stock
            where inv_stock.id = v_capa.id_inv_stock;

            select inv_stock_auxiliar.saldo
            into v_saldo_origen
            from public.inv_stock_auxiliar
            where inv_stock_auxiliar.id = v_capa.id;

            if v_stock_despues.existencia is distinct from v_stock.existencia - v_cantidad_salida
               or v_saldo_origen is distinct from v_capa.saldo - v_cantidad_salida then
                raise exception SQLSTATE 'E0002'
                    using
                        message = format(
                            '<p style="font-size: 12px; font-weight:bold">No se pudo completar la salida del producto %s.</p>',
                            registro.descripcion
                        ),
                        detail = format(
                            'La salida de la partida %s no actualizó la existencia o el saldo de la capa FIFO %s.',
                            registro.id_doc_compra_detalle, v_capa.id
                        ),
                        hint = 'No se guardó el consumo. Solicita revisar los movimientos de inventario del producto.';
            end if;

            v_cantidad_pendiente := v_cantidad_pendiente - v_cantidad_salida;
            exit when v_cantidad_pendiente = 0;
        end loop;

        -- La ausencia de capas suficientes debe fallar: nunca aceptar una
        -- salida parcial como si se hubiera consumido toda la partida.
        if v_cantidad_pendiente > 0 then
            raise exception SQLSTATE 'E0002'
                using
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">No hay existencias suficientes de %s para completar el consumo.</p>',
                        registro.descripcion
                    ),
                    detail = format(
                        'Partida %s: solicitadas=%s, pendientes=%s, almacén=%s.',
                        registro.id_doc_compra_detalle, registro.cantidad,
                        v_cantidad_pendiente, Documento.id_inv_almacen_sale
                    ),
                    hint = 'Revisa las existencias del almacén o ajusta la cantidad solicitada.';
        end if;
    end loop;

    --==================================================================================================================
    return to_jsonb(p_id_doc_compra_encabezado);
end;
$$;