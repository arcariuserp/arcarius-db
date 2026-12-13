/*
funcion para corregir movimientos de kardex con base en ID del producto y ID del almacen, esta funcion se ejecuta desde la ventana de Kardex
*/

create or replace function inventario.set_kardex_reprocesa(p_id_inv_producto bigint, p_id_inv_almacen bigint) returns integer
	language plpgsql
as $$
declare
    r_almacenes record;
begin
    --==================================================================================================================
	-- Fecha: 2025-11-06
	-- Nombre: Jose Angeles
	-- Observaciones: Funcion para corregir movimientos de karde con base en ID del producto.
	-- Esta funcion se ejecuta desde la ventana de Kardex
	--==================================================================================================================
    -- Genera las existencias del producto con base en sus entradas y salidas
    --======================================================================================================================
	--perform(select inventario.recalcular_existencia(p_id_inv_producto, p_id_inv_almacen));
	--======================================================================================================================
	-- Procesamos los costos, para asignar el costo de compra a los registros de venta o salida de productos.
	--======================================================================================================================
	UPDATE public.inv_stock_auxiliar
        SET
            costo_ml = (
                SELECT costo_ml
                FROM public.inv_stock_auxiliar
                WHERE id = inv_stock_auxiliar.id_inv_stock_auxiliar
            ),
            costo_me = (
                SELECT costo_me
                FROM public.inv_stock_auxiliar
                WHERE id = inv_stock_auxiliar.id_inv_stock_auxiliar
            ),
            tc = (
                SELECT tc
                FROM public.inv_stock_auxiliar
                WHERE id = inv_stock_auxiliar.id_inv_stock_auxiliar
            ),
            id_fin_moneda = (
                SELECT id_fin_moneda
                FROM public.inv_stock_auxiliar
                WHERE id = inv_stock_auxiliar.id_inv_stock_auxiliar
            )
        WHERE
            inv_stock_auxiliar.id_inv_producto = p_id_inv_producto
            and inv_stock_auxiliar.id_inv_almacen = p_id_inv_almacen
            and inv_stock_auxiliar.cerrado = false
            AND EXISTS (
                SELECT 1
                FROM public.inv_stock_auxiliar
                WHERE id = inv_stock_auxiliar.id_inv_stock_auxiliar
                AND (
                    inv_stock_auxiliar.costo_ml IS DISTINCT FROM costo_ml
                    OR inv_stock_auxiliar.costo_me IS DISTINCT FROM costo_me
                    OR inv_stock_auxiliar.tc IS DISTINCT FROM tc
                    OR inv_stock_auxiliar.id_fin_moneda IS DISTINCT FROM id_fin_moneda
                )
            );
    --======================================================================================================================
    -- Ajusta las existencias, pedido y valuaciones acumuladas del producto
    --======================================================================================================================
    WITH movimientos AS (
        SELECT
            inv_stock_auxiliar.id,
            inv_stock_auxiliar.id_inv_producto,
            inv_stock_auxiliar.id_inv_ubicacion,
            coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha) as fecha,
            inv_stock_auxiliar.entra,
            inv_stock_auxiliar.sale,
            -- Existencia acumulada por producto
            SUM(entra - sale) OVER (
                partition by inv_stock_auxiliar.id_inv_ubicacion
                ORDER BY inv_stock_auxiliar.id_inv_ubicacion, coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha), inv_stock_auxiliar.id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS existencia_acumulada,
            -- Pedidos acumulado por producto
            SUM(pedido) OVER (
                partition by inv_stock_auxiliar.id_inv_ubicacion
                ORDER BY inv_stock_auxiliar.id_inv_ubicacion, coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha), inv_stock_auxiliar.id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS pedido_acumulado,
            -- Valuacion ML acumulada
            SUM((entra * costo_ml) - (sale * costo_ml)) OVER (
                partition by inv_stock_auxiliar.id_inv_ubicacion
                ORDER BY coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha), inv_stock_auxiliar.id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS valuacion_ml_acumulada,
            -- Valuacion ME acumulada
            SUM((entra * costo_me) - (sale * costo_me)) OVER (
                partition by inv_stock_auxiliar.id_inv_ubicacion
                ORDER BY inv_stock_auxiliar.id_inv_ubicacion, coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha), inv_stock_auxiliar.id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS valuacion_me_acumulada
        FROM public.inv_stock_auxiliar
            left join public.doc_compra_estatus on doc_compra_estatus.id = inv_stock_auxiliar.id_doc_compra_estatus
            left join public.doc_venta_estatus on doc_venta_estatus.id = inv_stock_auxiliar.id_doc_venta_estatus
        where
            inv_stock_auxiliar.id_inv_producto = p_id_inv_producto
            and inv_stock_auxiliar.id_inv_almacen = p_id_inv_almacen
            and inv_stock_auxiliar.cerrado = false
    )
    UPDATE public.inv_stock_auxiliar a
    SET
        existencia = m.existencia_acumulada,
        pedido_saldo = m.pedido_acumulado,
        valuacion_ml = m.valuacion_ml_acumulada,
        valuacion_me = m.valuacion_me_acumulada
    FROM movimientos m
    WHERE a.id = m.id;
    --==================================================================================================================
    -- Aseguramos que las existencias esten en ceros para recibir nuevos datos calculados
    --==================================================================================================================
    UPDATE public.inv_stock
    SET
        existencia = 0,
        pedido = 0,
        valuacion_ml = 0,
        valuacion_me = 0
    WHERE
        id_inv_producto = p_id_inv_producto
        AND id_inv_almacen = p_id_inv_almacen;
    --======================================================================================================================
    -- Ajusta las existencias, pedido y valuaciones acumuladas del producto en la tabla de Stock o Existencias
    --======================================================================================================================
    WITH ultimos_valores AS (
        SELECT
            DISTINCT ON (id_inv_stock)
            id_inv_stock,
            existencia,
            pedido_saldo,
            valuacion_ml,
            valuacion_me
        FROM public.inv_stock_auxiliar
            left join public.doc_compra_estatus on doc_compra_estatus.id = inv_stock_auxiliar.id_doc_compra_estatus
            left join public.doc_venta_estatus on doc_venta_estatus.id = inv_stock_auxiliar.id_doc_venta_estatus
        WHERE
            id_inv_stock IS NOT NULL
            and inv_stock_auxiliar.id_inv_producto = p_id_inv_producto
            and inv_stock_auxiliar.id_inv_almacen = p_id_inv_almacen
            and inv_stock_auxiliar.cerrado = false
        ORDER BY
            id_inv_stock,
            coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha) DESC,
            inv_stock_auxiliar.id DESC
    )
    UPDATE public.inv_stock
    SET
        existencia = ultimos_valores.existencia,
        pedido = ultimos_valores.pedido_saldo,
        valuacion_ml   = ultimos_valores.valuacion_ml,
        valuacion_me   = ultimos_valores.valuacion_me
    FROM ultimos_valores
    WHERE inv_stock.id = ultimos_valores.id_inv_stock;
    --======================================================================================================================
	-- Revisa y genera los saldos del producto con base en sus entradas y salidas
	--======================================================================================================================
	if p_id_inv_almacen < 0 then
	    for r_almacenes in select id from public.inv_almacen order by id
	    loop
            perform(select inventario.recalcular_saldos(p_id_inv_producto, r_almacenes.id));
        end loop;
    else
        perform(select inventario.recalcular_saldos(p_id_inv_producto, p_id_inv_almacen));
    end if;
    --======================================================================================================================
    return 1;
end;
$$;


/*
Identificar las entradas y con base en el id_inv_stock_auxiliar poder obtener todas las salidas y
calcular el saldo consumido de la entrada correspondiente.
Esta funcion complementa a la funcion set_kardex_reprocesa() y se ejecuta desde esta funcion.
*/

create or replace function inventario.recalcular_saldos(p_id_inv_producto bigint, p_id_inv_almacen bigint) returns void
	language plpgsql
as $$
DECLARE
    v_last_exist numeric := 0;
    v_sum_saldos numeric := 0;
    v_eps        numeric := 1e-9;
    v_ubicaciones record;
BEGIN
    --==================================================================================================================
	-- Fecha: 2025-11-06
	-- Nombre: Jose Angeles
	-- Observaciones: Identificar las entradas y con base en el id_inv_stock_auxiliar poder obtener todas las salidas y
	-- calcular el saldo consumido de la entrada correspondiente.
	-- Fecha: 2026-01-18
	-- Nombre: Jose Angeles
	-- Observaciones: Se ajusta para integrr las ubicaciones de los productos
	--==================================================================================================================
    -- Exclusión por producto
    PERFORM pg_advisory_xact_lock(p_id_inv_producto);
    --==================================================================================================================
    -- Obtenemos los registros de movimientos cancelados para lo cual se utiliza la columna "id_doc_compra_detalle",
    -- para colocar de manera inicial saldo = 0.
    -- Ademas estos registros no deberan ser considerados en el resto del proceso de generacion de saldos
    --==================================================================================================================
    with cancelados as (
        select
            id_doc_compra_detalle,
            sum(entra)
        from public.inv_stock_auxiliar
        where
            inv_stock_auxiliar.id_inv_producto = p_id_inv_producto
            and inv_stock_auxiliar.id_inv_almacen = p_id_inv_almacen
            and inv_stock_auxiliar.id_doc_compra_detalle is not null
            and inv_stock_auxiliar.cerrado = false
        group by id_doc_compra_detalle
        having sum(entra) = 0
    )
    update public.inv_stock_auxiliar set saldo = 0
    from cancelados
    where
        cancelados.id_doc_compra_detalle = inv_stock_auxiliar.id_doc_compra_detalle
        and inv_stock_auxiliar.saldo <> 0;
    --==================================================================================================================
    -- Comenzamos recorrido por las ubicaciones utilizadas para el producto dentro de inv_stock
    --==================================================================================================================
    for v_ubicaciones in
        select
            inv_stock.id_inv_ubicacion,
            inv_ubicacion.descripcion
        from inv_stock
            inner join inv_ubicacion on inv_ubicacion.id = inv_stock.id_inv_ubicacion
        where
            inv_stock.id_inv_producto = p_id_inv_producto
            and inv_stock.id_inv_almacen = p_id_inv_almacen
    loop
        --==================================================================================================================
        -- Base de movimientos del producto
        --==================================================================================================================
        with cancelaciones_compra as (
            select
                doc_compra_detalle.id as id_doc_compra_detalle
            from public.doc_compra_encabezado
                inner join public.doc_compra_detalle
                on doc_compra_detalle.id_doc_compra_encabezado = doc_compra_encabezado.id
                    and doc_compra_detalle.id_inv_producto = p_id_inv_producto
            where
                doc_compra_encabezado.id_doc_estatus = 3
        ),
        cancelaciones_venta as (
            select
                doc_venta_detalle.id as id_doc_venta_detalle
            from public.doc_venta_encabezado
                inner join public.doc_venta_detalle
                on doc_venta_detalle.id_doc_venta_encabezado = doc_venta_encabezado.id
                    and doc_venta_detalle.id_inv_producto = p_id_inv_producto
            where
                doc_venta_encabezado.id_doc_estatus = 3
        )
        ,base AS (
            SELECT
                inv_stock_auxiliar.id,
                inv_stock_auxiliar.id_inv_ubicacion,
                inv_stock_auxiliar.entra,
                inv_stock_auxiliar.sale,
                COALESCE(doc_compra_estatus.fecha, doc_venta_estatus.fecha) AS fecha,
                inv_stock_auxiliar.existencia,
                inv_stock_auxiliar.ctrl_serie,
                inv_stock_auxiliar.ctrl_lote,
                inv_stock_auxiliar.ctrl_pedimento,
                inv_stock_auxiliar.ctrl_fecha_caducidad,
                inv_stock_auxiliar.id_inv_stock_auxiliar
            FROM public.inv_stock_auxiliar
                LEFT JOIN public.doc_compra_estatus ON doc_compra_estatus.id = inv_stock_auxiliar.id_doc_compra_estatus
                LEFT JOIN public.doc_venta_estatus ON doc_venta_estatus.id = inv_stock_auxiliar.id_doc_venta_estatus
                left join cancelaciones_compra on cancelaciones_compra.id_doc_compra_detalle = inv_stock_auxiliar.id_doc_compra_detalle
                left join cancelaciones_venta on cancelaciones_venta.id_doc_venta_detalle = inv_stock_auxiliar.id_doc_venta_detalle
            WHERE
                inv_stock_auxiliar.id_inv_producto = p_id_inv_producto
                and inv_stock_auxiliar.id_inv_almacen = p_id_inv_almacen
                and inv_stock_auxiliar.id_inv_ubicacion = v_ubicaciones.id_inv_ubicacion
                and inv_stock_auxiliar.cerrado = false
                and cancelaciones_compra.id_doc_compra_detalle is null
                and cancelaciones_venta.id_doc_venta_detalle is null
        )
        -- Ventas + devoluciones agrupadas por entrada original
        ,ventas_por_entrada AS (
            SELECT
                base.id_inv_stock_auxiliar AS id_entrada,
                SUM(base.sale) AS neto_ventas  -- puede ser negativo (devolución)
            FROM base
            WHERE
                base.id_inv_stock_auxiliar IS NOT NULL
            GROUP BY
                base.id_inv_stock_auxiliar
        )
        -- Cancelaciones de compra agrupadas por entrada original
        -- Las cancelaciones de las compras estan negativas
        ,cancelaciones_por_entrada AS (
            SELECT
                base.id_inv_stock_auxiliar AS id_entrada,
                SUM(base.entra) AS total_cancelado
            FROM base
            WHERE
                base.entra < 0
                and base.id_inv_stock_auxiliar is not null
            GROUP BY base.id_inv_stock_auxiliar
        )
        -- Entradas con numero de control (serie o pedimento)
        ,entradas_controladas AS (
            SELECT
                base.id,
                base.entra,
                COALESCE(ventas_por_entrada.neto_ventas, 0) AS neto_ventas,
                COALESCE(cancelaciones_por_entrada.total_cancelado, 0) AS total_cancelado
            FROM base
                LEFT JOIN ventas_por_entrada ON base.id = ventas_por_entrada.id_entrada
                LEFT JOIN cancelaciones_por_entrada ON base.id = cancelaciones_por_entrada.id_entrada
            WHERE base.entra > 0
                AND (
                    base.ctrl_serie IS NOT NULL
                    OR base.ctrl_lote IS NOT NULL
                    OR base.ctrl_pedimento IS NOT NULL
                    OR base.ctrl_fecha_caducidad IS NOT NULL
                )
        )
        -- Entradas sin control (FIFO puro)
        ,tot AS (
            SELECT
                SUM(GREATEST(entra, 0)) AS pos_entra,
                SUM(sale)               AS total_sale,
                SUM(GREATEST(-entra, 0)) AS neg_entra_abs
            FROM base
            WHERE
                ctrl_serie IS NULL
                AND ctrl_lote IS NULL
                AND ctrl_pedimento IS NULL
                AND ctrl_fecha_caducidad IS NULL
        )
        ,s_val AS (
            SELECT
                LEAST(
                    GREATEST((t.total_sale + t.neg_entra_abs), 0),
                    t.pos_entra
                ) AS S
            FROM tot t
        )
        ,entradas_fifo AS (
            SELECT
                b.id,
                b.entra,
                b.fecha,
                SUM(b.entra) OVER (ORDER BY b.fecha, b.id) AS cum_e,
                SUM(b.entra) OVER (
                    ORDER BY b.fecha, b.id
                    ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
                ) AS cum_e_prev
            FROM base b
            WHERE
                b.entra > 0
                AND (
                    b.ctrl_serie IS NULL
                    AND b.ctrl_lote IS NULL
                    AND b.ctrl_pedimento IS NULL
                    AND b.ctrl_fecha_caducidad IS NULL
                )
        )
        -- Resultado combinado: series + FIFO
        ,calc AS (
            -- Saldo controlado con devoluciones y cancelaciones
            SELECT
                id,
                GREATEST(entra - neto_ventas + total_cancelado, 0) AS saldo_calc
            FROM entradas_controladas
            UNION ALL
            -- Saldo FIFO para productos sin control
            SELECT
                entradas_fifo.id,
                ( entradas_fifo.entra
                  - ( LEAST(s.S, entradas_fifo.cum_e) - LEAST(s.S, COALESCE(entradas_fifo.cum_e_prev, 0)) )
                )::numeric AS saldo_calc
            FROM entradas_fifo
            CROSS JOIN s_val s
        )
        --==================================================================================================================
        -- Actualización del saldo en su posicion correspondiente que debe ser cuando se registro la entrada
        --==================================================================================================================
        UPDATE public.inv_stock_auxiliar
        SET saldo = c.saldo_calc
        FROM calc c
        WHERE
            inv_stock_auxiliar.id = c.id
            AND inv_stock_auxiliar.saldo IS DISTINCT FROM c.saldo_calc;
        --==================================================================================================================
        -- Validación final: existencia vs sum(saldo)
        --==================================================================================================================
        SELECT existencia
        INTO v_last_exist
        FROM (
            SELECT b.existencia
            FROM (
                SELECT
                    s.existencia,
                    COALESCE(c.fecha, v.fecha) AS fecha,
                    s.id
                FROM public.inv_stock_auxiliar s
                    LEFT JOIN public.doc_compra_estatus c ON c.id = s.id_doc_compra_estatus
                    LEFT JOIN public.doc_venta_estatus  v ON v.id = s.id_doc_venta_estatus
                WHERE
                    s.id_inv_producto = p_id_inv_producto
                    and s.id_inv_almacen = p_id_inv_almacen
                    and s.id_inv_ubicacion = v_ubicaciones.id_inv_ubicacion
                    and s.cerrado = false
            ) b
            ORDER BY
                b.fecha DESC,
                b.id DESC
            LIMIT 1
        ) z;
        --==================================================================================================================
        -- Obtenemos la suma de todos los saldos con respecto a un producto en su almamcen
        --==================================================================================================================
        SELECT COALESCE(SUM(inv_stock_auxiliar.saldo), 0)
        INTO v_sum_saldos
        FROM public.inv_stock_auxiliar
        WHERE
            inv_stock_auxiliar.id_inv_producto = p_id_inv_producto
            and inv_stock_auxiliar.id_inv_almacen = p_id_inv_almacen
            and inv_stock_auxiliar.id_inv_ubicacion = v_ubicaciones.id_inv_ubicacion
            and inv_stock_auxiliar.cerrado = false
            AND COALESCE(inv_stock_auxiliar.entra, 0) > 0;
        --==================================================================================================================
        IF abs(v_sum_saldos - v_last_exist) > v_eps THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                        'Ubicacion: %s <br/>Suma de saldos (=%s) no cuadra con última existencia (=%s) para producto %s, almacen %s',
                        v_ubicaciones.descripcion, v_sum_saldos, v_last_exist, p_id_inv_producto, p_id_inv_almacen
                    ),
                    detail = 'Tenemos problemas de validacion de existencias.',
                    hint   = 'Se deberá revisar con soporte para correccion, funcion: recalcular_saldos().';
        END IF;
    end loop;
END;
$$;