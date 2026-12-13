-- Requiere V20261212_01. Actualiza la v11 sin reprocesar datos.
CREATE OR REPLACE FUNCTION inventario.set_kardex_reprocesa_v11(
    p_id_inv_producto bigint, p_id_inv_almacen bigint
) RETURNS integer
LANGUAGE plpgsql
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
    m record;
    capa record;
    anterior_stock bigint;
    cantidad numeric;
    pendiente numeric;
    tomar numeric;
    importe_ml numeric;
    importe_me numeric;
    existencia_actual numeric;
    pedido_actual numeric;
    valor_ml numeric;
    valor_me numeric;
    origen bigint;
    candidatos bigint;
BEGIN
    IF p_id_inv_producto IS NULL OR p_id_inv_producto <= 0
        OR p_id_inv_almacen IS NULL OR p_id_inv_almacen = 0 THEN
        RAISE EXCEPTION USING ERRCODE = '22023',
            MESSAGE = 'Indique un producto positivo y un almacen positivo o negativo (todos).';
    END IF;

    PERFORM pg_advisory_xact_lock(p_id_inv_producto);

    CREATE TEMP TABLE kardex_v11_mov ON COMMIT DROP AS
    SELECT a.id, a.id_inv_stock, a.id_inv_almacen, a.id_inv_ubicacion,
           a.id_doc_compra_detalle, a.id_doc_venta_detalle,
           c.id_doc_compra_encabezado, c.id_doc_estatus AS estatus_compra,
           a.id_inv_stock_auxiliar, a.id_inv_stock_auxiliar_reversa,
           a.ctrl_serie, a.ctrl_lote, a.ctrl_pedimento, a.ctrl_fecha_caducidad,
           a.entra, a.sale, a.pedido, a.costo_ml, a.costo_me,
           CASE WHEN a.id_doc_compra_estatus IS NOT NULL AND a.id_doc_venta_estatus IS NULL THEN c.fecha
                WHEN a.id_doc_venta_estatus IS NOT NULL AND a.id_doc_compra_estatus IS NULL THEN v.fecha
                WHEN a.id_doc_compra_estatus IS NULL AND a.id_doc_venta_estatus IS NULL THEN a.fecha_registro
           END AS fecha,
           s.id IS NOT NULL AS stock_valido,
           0::numeric AS existencia, 0::numeric AS pedido_saldo,
           0::numeric AS valuacion_ml, 0::numeric AS valuacion_me,
           NULL::numeric AS nuevo_costo_ml, NULL::numeric AS nuevo_costo_me,
           0::numeric AS saldo
    FROM public.inv_stock_auxiliar a
    LEFT JOIN public.doc_compra_estatus c ON c.id = a.id_doc_compra_estatus
    LEFT JOIN public.doc_venta_estatus v ON v.id = a.id_doc_venta_estatus
    LEFT JOIN public.inv_stock s ON s.id = a.id_inv_stock
        AND s.id_inv_producto = a.id_inv_producto AND s.id_inv_almacen = a.id_inv_almacen
        AND s.id_inv_ubicacion IS NOT DISTINCT FROM a.id_inv_ubicacion
    WHERE a.id_inv_producto = p_id_inv_producto AND a.cerrado IS FALSE
      AND (p_id_inv_almacen < 0 OR a.id_inv_almacen = p_id_inv_almacen);

    ALTER TABLE pg_temp.kardex_v11_mov ADD PRIMARY KEY (id);
    CREATE INDEX ON pg_temp.kardex_v11_mov (id_inv_stock, fecha, id)
        WHERE entra > 0;

    -- Imputaciones efectivas de las salidas, usadas para restaurar las capas
    -- y los costos originales si se revierte una salida.
    CREATE TEMP TABLE kardex_v11_consumo (
        salida bigint NOT NULL,
        entrada bigint NOT NULL,
        reversible numeric NOT NULL,
        PRIMARY KEY (salida, entrada)
    ) ON COMMIT DROP;

    FOR m IN SELECT * FROM pg_temp.kardex_v11_mov ORDER BY id_inv_stock, fecha, id
    LOOP
        IF NOT m.stock_valido OR m.fecha IS NULL OR m.entra IS NULL OR m.sale IS NULL
           OR (m.entra <> 0 AND m.sale <> 0)
           OR m.entra = 'NaN'::numeric OR m.sale = 'NaN'::numeric
           OR m.pedido = 'NaN'::numeric THEN
            RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                'Kardex FIFO: movimiento %s invalido (stock, fecha, cantidades o pedido). Producto %s, almacen %s, ubicacion %s.',
                m.id, p_id_inv_producto, m.id_inv_almacen, m.id_inv_ubicacion);
        END IF;

        IF anterior_stock IS DISTINCT FROM m.id_inv_stock THEN
            anterior_stock := m.id_inv_stock;
            existencia_actual := 0;
            pedido_actual := 0;
            valor_ml := 0;
            valor_me := 0;
        END IF;

        cantidad := m.entra - m.sale;
        importe_ml := 0;
        importe_me := 0;

        IF m.entra > 0 THEN
            IF m.id_inv_stock_auxiliar_reversa IS NOT NULL
               OR m.costo_ml IS NULL OR m.costo_me IS NULL
               OR m.costo_ml < 0 OR m.costo_me < 0
               OR m.costo_ml = 'NaN'::numeric OR m.costo_me = 'NaN'::numeric THEN
                RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                    'Kardex FIFO: entrada %s con costo invalido o reversa no identificada como venta negativa.', m.id);
            END IF;
            importe_ml := cantidad * m.costo_ml;
            importe_me := cantidad * m.costo_me;
            UPDATE pg_temp.kardex_v11_mov SET saldo = cantidad WHERE id = m.id;

        ELSIF m.entra < 0 THEN
            -- La cancelacion de compra retira su propia capa; nunca otra compra.
            origen := coalesce(m.id_inv_stock_auxiliar_reversa, m.id_inv_stock_auxiliar);
            SELECT count(*), min(e.id) INTO candidatos, origen
            FROM pg_temp.kardex_v11_mov e
            WHERE e.id_inv_stock = m.id_inv_stock AND e.entra > 0
              AND (e.fecha, e.id) < (m.fecha, m.id)
              AND (e.ctrl_serie, e.ctrl_lote, e.ctrl_pedimento, e.ctrl_fecha_caducidad)
                  IS NOT DISTINCT FROM (m.ctrl_serie, m.ctrl_lote, m.ctrl_pedimento, m.ctrl_fecha_caducidad)
              AND (e.id = origen OR (origen IS NULL AND e.id_doc_compra_detalle = m.id_doc_compra_detalle));
            IF candidatos <> 1 THEN
                RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                    'Kardex FIFO: cancelacion de compra %s sin una entrada abierta de origen inequivoca.', m.id);
            END IF;
            SELECT e.saldo, e.costo_ml, e.costo_me INTO capa FROM pg_temp.kardex_v11_mov e WHERE e.id = origen;
            IF capa.saldo < -cantidad THEN
                RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                    'Kardex FIFO: cancelacion %s solicita %s unidades de la entrada %s, con saldo %s.',
                    m.id, -cantidad, origen, capa.saldo);
            END IF;
            importe_ml := cantidad * capa.costo_ml;
            importe_me := cantidad * capa.costo_me;
            UPDATE pg_temp.kardex_v11_mov SET saldo = saldo + cantidad WHERE id = origen;

        ELSIF m.sale > 0 THEN
            pendiente := m.sale;
            FOR capa IN
                SELECT e.id, e.saldo, e.costo_ml, e.costo_me
                FROM pg_temp.kardex_v11_mov e
                WHERE e.id_inv_stock = m.id_inv_stock AND e.entra > 0 AND e.saldo > 0
                  AND (e.fecha, e.id) < (m.fecha, m.id)
                  AND (e.ctrl_serie, e.ctrl_lote, e.ctrl_pedimento, e.ctrl_fecha_caducidad)
                      IS NOT DISTINCT FROM (m.ctrl_serie, m.ctrl_lote, m.ctrl_pedimento, m.ctrl_fecha_caducidad)
                  AND (m.id_inv_stock_auxiliar IS NULL OR e.id = m.id_inv_stock_auxiliar
                       OR (m.ctrl_serie IS NULL AND m.ctrl_lote IS NULL
                           AND m.ctrl_pedimento IS NULL AND m.ctrl_fecha_caducidad IS NULL))
                ORDER BY e.fecha, e.id
            LOOP
                tomar := least(pendiente, capa.saldo);
                UPDATE pg_temp.kardex_v11_mov SET saldo = saldo - tomar WHERE id = capa.id;
                INSERT INTO pg_temp.kardex_v11_consumo VALUES (m.id, capa.id, tomar);
                importe_ml := importe_ml - tomar * capa.costo_ml;
                importe_me := importe_me - tomar * capa.costo_me;
                pendiente := pendiente - tomar;
                EXIT WHEN pendiente = 0;
            END LOOP;
            IF pendiente > 0 THEN
                RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                    'Kardex FIFO: faltan %s unidades en la salida %s (producto %s, almacen %s, ubicacion %s).',
                    pendiente, m.id, p_id_inv_producto, m.id_inv_almacen, m.id_inv_ubicacion);
            END IF;

        ELSIF m.sale < 0 THEN
            -- La reversa explicita es autoritativa. En documentos legacy,
            -- resolver primero por detalle, incluyendo salidas de compras.
            WITH posibles AS (
                SELECT s.id,
                       CASE
                           WHEN s.id = m.id_inv_stock_auxiliar_reversa THEN 1
                           WHEN m.id_doc_venta_detalle IS NOT NULL
                                AND s.id_doc_venta_detalle = m.id_doc_venta_detalle THEN 2
                           WHEN m.id_doc_compra_detalle IS NOT NULL
                                AND s.id_doc_compra_detalle = m.id_doc_compra_detalle THEN 2
                           WHEN m.estatus_compra = 3
                                AND s.id_doc_compra_encabezado = m.id_doc_compra_encabezado THEN 3
                       END AS prioridad
                FROM pg_temp.kardex_v11_mov s
                WHERE s.id_inv_stock = m.id_inv_stock AND s.sale > 0
                  AND (s.fecha, s.id) < (m.fecha, m.id)
                  AND (s.ctrl_serie, s.ctrl_lote, s.ctrl_pedimento, s.ctrl_fecha_caducidad)
                      IS NOT DISTINCT FROM (m.ctrl_serie, m.ctrl_lote, m.ctrl_pedimento, m.ctrl_fecha_caducidad)
                  AND (m.id_inv_stock_auxiliar_reversa IS NULL OR s.id = m.id_inv_stock_auxiliar_reversa)
            ),
            preferidos AS (
                SELECT id FROM posibles
                WHERE prioridad = (SELECT min(prioridad) FROM posibles)
            )
            SELECT count(*), min(id) INTO candidatos, origen FROM preferidos;

            IF candidatos <> 1 THEN
                RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                    'Kardex FIFO: devolucion %s sin una salida abierta de origen inequivoca.', m.id),
                    DETAIL = format(
                        'Producto %s, almacen %s, ubicacion %s. Candidatos %s; reversa %s; detalle venta %s; detalle compra %s; encabezado compra %s.',
                        p_id_inv_producto, m.id_inv_almacen, m.id_inv_ubicacion, candidatos,
                        m.id_inv_stock_auxiliar_reversa, m.id_doc_venta_detalle, m.id_doc_compra_detalle,
                        m.id_doc_compra_encabezado);
            END IF;
            pendiente := cantidad;
            FOR capa IN
                SELECT e.id, e.costo_ml, e.costo_me, c.reversible
                FROM pg_temp.kardex_v11_consumo c
                JOIN pg_temp.kardex_v11_mov e ON e.id = c.entrada
                WHERE c.salida = origen AND c.reversible > 0
                ORDER BY e.fecha DESC, e.id DESC
            LOOP
                tomar := least(pendiente, capa.reversible);
                UPDATE pg_temp.kardex_v11_mov SET saldo = saldo + tomar WHERE id = capa.id;
                UPDATE pg_temp.kardex_v11_consumo SET reversible = reversible - tomar
                WHERE salida = origen AND entrada = capa.id;
                importe_ml := importe_ml + tomar * capa.costo_ml;
                importe_me := importe_me + tomar * capa.costo_me;
                pendiente := pendiente - tomar;
                EXIT WHEN pendiente = 0;
            END LOOP;
            IF pendiente > 0 THEN
                RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                    'Kardex FIFO: devolucion %s excede en %s unidades el saldo reversible de la salida %s.',
                    m.id, pendiente, origen);
            END IF;
        END IF;

        existencia_actual := existencia_actual + cantidad;
        pedido_actual := pedido_actual + coalesce(m.pedido, 0);
        valor_ml := valor_ml + importe_ml;
        valor_me := valor_me + importe_me;

        IF existencia_actual < 0 OR valor_ml < 0 OR valor_me < 0
            OR (existencia_actual = 0 AND (valor_ml <> 0 OR valor_me <> 0)) THEN
            RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
                'Kardex FIFO: movimiento %s no concilia. Existencia %s, ML %s, ME %s.',
                m.id, existencia_actual, valor_ml, valor_me);
        END IF;

        UPDATE pg_temp.kardex_v11_mov SET
            existencia = existencia_actual, pedido_saldo = pedido_actual,
            valuacion_ml = round(valor_ml, 6), valuacion_me = round(valor_me, 6),
            nuevo_costo_ml = CASE WHEN m.entra <= 0 AND cantidad <> 0 THEN round(importe_ml / cantidad, 6) END,
            nuevo_costo_me = CASE WHEN m.entra <= 0 AND cantidad <> 0 THEN round(importe_me / cantidad, 6) END
        WHERE id = m.id;
    END LOOP;

    IF EXISTS (
        WITH capas AS (
            SELECT id_inv_stock, sum(saldo) AS unidades,
                   round(sum(saldo * costo_ml) FILTER (WHERE saldo > 0), 6) AS ml,
                   round(sum(saldo * costo_me) FILTER (WHERE saldo > 0), 6) AS me
            FROM pg_temp.kardex_v11_mov GROUP BY id_inv_stock
        ),
        ultimo AS (
            SELECT DISTINCT ON (id_inv_stock) id_inv_stock, existencia, valuacion_ml, valuacion_me
            FROM pg_temp.kardex_v11_mov ORDER BY id_inv_stock, fecha DESC, id DESC
        )
        SELECT 1 FROM ultimo u JOIN capas c USING (id_inv_stock)
        WHERE (u.existencia, u.valuacion_ml, u.valuacion_me)
              IS DISTINCT FROM (c.unidades, coalesce(c.ml, 0), coalesce(c.me, 0))
    ) THEN
        RAISE EXCEPTION USING ERRCODE = 'E0002', MESSAGE = format(
            'Kardex FIFO: las capas del producto %s no concilian con su existencia o valuacion final.', p_id_inv_producto);
    END IF;

    UPDATE public.inv_stock_auxiliar a SET
        existencia = k.existencia, pedido_saldo = k.pedido_saldo, saldo = k.saldo,
        valuacion_ml = k.valuacion_ml, valuacion_me = k.valuacion_me,
        costo_ml = coalesce(k.nuevo_costo_ml, a.costo_ml), costo_me = coalesce(k.nuevo_costo_me, a.costo_me)
    FROM pg_temp.kardex_v11_mov k
    WHERE a.id = k.id AND a.cerrado IS FALSE
      AND (a.existencia, a.pedido_saldo, a.saldo, a.valuacion_ml, a.valuacion_me, a.costo_ml, a.costo_me)
          IS DISTINCT FROM
          (k.existencia, k.pedido_saldo, k.saldo, k.valuacion_ml, k.valuacion_me,
           coalesce(k.nuevo_costo_ml, a.costo_ml), coalesce(k.nuevo_costo_me, a.costo_me));

    WITH ultimo AS (
        SELECT DISTINCT ON (id_inv_stock) id_inv_stock, existencia, pedido_saldo, valuacion_ml, valuacion_me
        FROM pg_temp.kardex_v11_mov ORDER BY id_inv_stock, fecha DESC, id DESC
    )
    UPDATE public.inv_stock s SET
        existencia = u.existencia, pedido = u.pedido_saldo,
        valuacion_ml = u.valuacion_ml, valuacion_me = u.valuacion_me
    FROM ultimo u WHERE s.id = u.id_inv_stock
      AND (s.existencia, s.pedido, s.valuacion_ml, s.valuacion_me)
          IS DISTINCT FROM (u.existencia, u.pedido_saldo, u.valuacion_ml, u.valuacion_me);

    DROP TABLE pg_temp.kardex_v11_consumo, pg_temp.kardex_v11_mov;
    RETURN 1;
END;
$$;
