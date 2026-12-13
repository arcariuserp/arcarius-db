/*
funcion inventario.set_venta_cancela
Objetivo: restituir las existencias disminuidas por inventario.set_venta_disminuye sin modificar ni borrar los movimientos originales del kardex.

*/

CREATE OR REPLACE FUNCTION inventario.set_venta_cancela(
    p_id_usuario bigint,
    p_id_doc_venta_encabezado bigint
)
RETURNS bigint
LANGUAGE plpgsql
AS $$
DECLARE
    v_id_doc_venta_estatus_cancelacion bigint;
    v_estatus bigint;
    v_salida record;
    v_stock_antes record;
    v_stock_despues record;
    v_origen_antes record;
    v_origen_despues record;
BEGIN
    --==================================================================================================================
    -- inventario.c_venta_cancela
    -- Objetivo: restituir las existencias disminuidas por inventario.set_venta_disminuye
    --           sin modificar ni borrar los movimientos originales del kardex.
    -- Uso:     SELECT inventario.c_venta_cancela(id_usuario, id_doc_venta_encabezado);
    -- Orden:   el documento y su fila en doc_venta_estatus deben tener previamente
    --          el estatus documental 3 (cancelado), en la misma transaccion.
    --
    -- Cada salida original genera una entrada inversa que conserva el producto,
    -- almacen, ubicacion, costo, moneda y numeros de control de aquella salida.
    -- Al leer las salidas reales tambien se incluyen componentes de preparados;
    -- no se vuelve a consultar una receta que pudo haber cambiado despues.
    --
    -- Contrato con los triggers existentes de inv_stock_auxiliar: al insertar la
    -- entrada deben sumar la existencia y valuacion a inv_stock, restituir pedido
    -- y devolver la cantidad al saldo de la capa FIFO referida. Si no ocurre,
    -- esta funcion emite una excepcion y se revierte toda la operacion.
    -- p_id_usuario se valida como dato de la llamada; este kardex no muestra en
    -- el codigo disponible una columna de auditoria donde se pueda registrar.
    --==================================================================================================================
    -- 1. Comprobar los datos basicos antes de tomar bloqueos.
    IF p_id_usuario IS NULL OR p_id_doc_venta_encabezado IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">No se puede cancelar la venta: falta identificar al usuario o al documento.</p>'
                ),
                detail = format(
                    'Usuario=%s; documento=%s.',
                    COALESCE(p_id_usuario::text, 'sin indicar'),
                    COALESCE(p_id_doc_venta_encabezado::text, 'sin indicar')
                ),
                hint = 'Abre nuevamente el documento e intenta cancelar la venta.';
    END IF;

    -- 2. Bloquear el encabezado para impedir dos cancelaciones simultaneas
    --    de la misma venta. El bloqueo permanece hasta finalizar la transaccion.
    SELECT doc_venta_encabezado.id_doc_estatus
    INTO v_estatus
    FROM public.doc_venta_encabezado
    WHERE doc_venta_encabezado.id = p_id_doc_venta_encabezado
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">No se encontró la venta %s para cancelar.</p>',
                    p_id_doc_venta_encabezado
                ),
                detail = format('No existe doc_venta_encabezado.id=%s.', p_id_doc_venta_encabezado),
                hint = 'Verifica que el documento exista y vuelve a abrirlo antes de intentar la cancelación.';
    END IF;

    IF v_estatus IS DISTINCT FROM 3 THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">La venta %s aún no está marcada como cancelada.</p>',
                    p_id_doc_venta_encabezado
                ),
                detail = format('Estatus actual=%s; estatus requerido=3.', COALESCE(v_estatus::text, 'sin indicar')),
                hint = 'Registra primero la cancelación del documento y después restituye su inventario.';
    END IF;

    -- 3. Ligar todas las entradas inversas al movimiento de estatus de
    --    cancelacion mas reciente del documento, para conservar trazabilidad.
    SELECT doc_venta_estatus.id
    INTO v_id_doc_venta_estatus_cancelacion
    FROM public.doc_venta_estatus
    WHERE doc_venta_estatus.id_doc_venta_encabezado = p_id_doc_venta_encabezado
      AND doc_venta_estatus.id_doc_estatus = 3
    ORDER BY doc_venta_estatus.id DESC
    LIMIT 1;

    IF v_id_doc_venta_estatus_cancelacion IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">Falta el registro de cancelación de la venta %s.</p>',
                    p_id_doc_venta_encabezado
                ),
                detail = 'El encabezado está cancelado, pero no existe una fila correspondiente en doc_venta_estatus.',
                hint = 'Revisa el historial de estatus de la venta antes de volver a intentar la cancelación.';
    END IF;

    -- 4. Evitar entradas duplicadas. Si se detecta incluso una entrada previa
    --    de cancelacion, detener el proceso: tambien puede ser una reversa
    --    parcial registrada por otra rutina que necesita revision.
    IF EXISTS (
        SELECT 1
        FROM public.doc_venta_detalle
        INNER JOIN public.inv_stock_auxiliar
            ON inv_stock_auxiliar.id_doc_venta_detalle = doc_venta_detalle.id
        INNER JOIN public.doc_venta_estatus
            ON doc_venta_estatus.id = inv_stock_auxiliar.id_doc_venta_estatus
        WHERE doc_venta_detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
          AND doc_venta_estatus.id_doc_estatus = 3
          AND inv_stock_auxiliar.entra > 0
    ) THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING
                message = format(
                    '<p style="font-size: 12px; font-weight:bold">El inventario de la venta %s ya tiene movimientos de cancelación.</p>',
                    p_id_doc_venta_encabezado
                ),
                detail = 'Se encontraron entradas de inventario relacionadas con un estatus de cancelación de esta venta.',
                hint = 'Consulta los movimientos de inventario del documento antes de intentar cancelarlo otra vez.';
    END IF;

    -- 5. Procesar cada salida original, incluidas las de los componentes de
    --    preparados. Una salida puede pertenecer a una capa FIFO distinta;
    --    el ID del movimiento original fija cantidad, costo y controles.
    FOR v_salida IN
        SELECT inv_stock_auxiliar.*
        FROM public.doc_venta_detalle
        INNER JOIN public.inv_stock_auxiliar
            ON inv_stock_auxiliar.id_doc_venta_detalle = doc_venta_detalle.id
        WHERE doc_venta_detalle.id_doc_venta_encabezado = p_id_doc_venta_encabezado
          AND inv_stock_auxiliar.sale > 0
        ORDER BY inv_stock_auxiliar.id
    LOOP
        IF v_salida.id_inv_stock IS NULL OR v_salida.id_inv_stock_auxiliar IS NULL THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">No se puede devolver al almacén el producto de la partida %s.</p>',
                        v_salida.id_doc_venta_detalle
                    ),
                    detail = format(
                        'La salida de inventario %s no tiene registro de existencias o referencia a su entrada de origen.',
                        v_salida.id
                    ),
                    hint = 'Solicita revisar los movimientos de inventario de esta partida antes de cancelar la venta.';
        END IF;

        -- 6. Bloquear el saldo actual del producto en su almacen y ubicacion.
        --    El saldo puede diferir del que existia al hacer la venta, porque
        --    otros documentos pudieron modificarlo posteriormente.
        SELECT
            inv_stock.id_inv_producto,
            inv_stock.id_inv_almacen,
            inv_stock.id_inv_ubicacion,
            inv_stock.existencia,
            inv_stock.pedido,
            inv_stock.valuacion_ml,
            inv_stock.valuacion_me
        INTO v_stock_antes
        FROM public.inv_stock
        WHERE inv_stock.id = v_salida.id_inv_stock
        FOR UPDATE;

        IF NOT FOUND OR v_stock_antes.id_inv_producto IS DISTINCT FROM v_salida.id_inv_producto
                     OR v_stock_antes.id_inv_almacen IS DISTINCT FROM v_salida.id_inv_almacen
                     OR v_stock_antes.id_inv_ubicacion IS DISTINCT FROM v_salida.id_inv_ubicacion THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                        '<p style="font-size: 12px; font-weight:bold">No se puede restituir la existencia de la partida %s.</p>',
                        v_salida.id_doc_venta_detalle
                    ),
                    detail = format(
                        'La salida %s no coincide con el producto, almacén o ubicación de inv_stock.id=%s.',
                        v_salida.id, v_salida.id_inv_stock
                    ),
                    hint = 'Solicita revisar la ubicación y los movimientos de inventario de esta partida.';
        END IF;

        -- 7. Bloquear la capa de la cual se desconto la venta. La entrada
        --    inversa debe devolver cantidad a esta misma capa, aun si hay
        --    entradas posteriores del mismo producto con otros costos.
        SELECT inv_stock_auxiliar.id_inv_stock, inv_stock_auxiliar.saldo
        INTO v_origen_antes
        FROM public.inv_stock_auxiliar
        WHERE inv_stock_auxiliar.id = v_salida.id_inv_stock_auxiliar
        FOR UPDATE;

        IF NOT FOUND OR v_origen_antes.id_inv_stock IS DISTINCT FROM v_salida.id_inv_stock THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                    '<p style="font-size: 12px; font-weight:bold">No se encontró la entrada original del producto de la partida %s.</p>',
                        v_salida.id_doc_venta_detalle
                    ),
                    detail = format(
                        'La salida %s referencia la capa de origen %s, pero no pertenece al mismo registro de existencias.',
                        v_salida.id, v_salida.id_inv_stock_auxiliar
                    ),
                    hint = 'Solicita revisar la trazabilidad de inventario de esta partida.';
        END IF;

        -- 8. Insertar una entrada inversa, sin borrar la salida original:
        --    entra      = cantidad que salio;
        --    pedido     = negativo del pedido registrado al vender;
        --    costo      = el de la salida original;
        --    existencia = saldo ACTUAL + cantidad devuelta;
        --    valuacion  = valuacion ACTUAL + cantidad * costo original;
        --    saldo      = 0 en la fila inversa: el trigger debe restaurar
        --                 el saldo de la capa original referida.
        INSERT INTO public.inv_stock_auxiliar (
            id_inv_stock_auxiliar,
            id_inv_stock,
            id_inv_producto,
            id_inv_almacen,
            id_inv_ubicacion,
            id_doc_venta_detalle,
            id_doc_venta_estatus,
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
            pedido,
            backorder,
            produccion,
            ctrl_lote,
            ctrl_serie,
            ctrl_pedimento,
            ctrl_fecha_caducidad,
            ctrl_fecha_fabricacion,
            ctrl_fecha_pedimento
        )
        VALUES (
            v_salida.id_inv_stock_auxiliar,
            v_salida.id_inv_stock,
            v_salida.id_inv_producto,
            v_salida.id_inv_almacen,
            v_salida.id_inv_ubicacion,
            v_salida.id_doc_venta_detalle,
            v_id_doc_venta_estatus_cancelacion,
            v_salida.costo_ml,
            v_salida.costo_me,
            v_salida.id_fin_moneda,
            v_salida.tc,
            v_stock_antes.valuacion_ml + v_salida.sale * COALESCE(v_salida.costo_ml, 0),
            v_stock_antes.valuacion_me + v_salida.sale * COALESCE(v_salida.costo_me, 0),
            0,
            v_salida.sale * -1,
            v_stock_antes.existencia + v_salida.sale,
            0,
            -COALESCE(v_salida.pedido, 0),
            -COALESCE(v_salida.backorder, 0),
            -COALESCE(v_salida.produccion, 0),
            v_salida.ctrl_lote,
            v_salida.ctrl_serie,
            v_salida.ctrl_pedimento,
            v_salida.ctrl_fecha_caducidad,
            v_salida.ctrl_fecha_fabricacion,
            v_salida.ctrl_fecha_pedimento
        );

        -- 9. Verificar el resultado del trigger inmediatamente. Asi se evita
        --    confirmar una entrada visible en el kardex sin su correspondiente
        --    aumento de inv_stock, pedido, valuacion y saldo FIFO de origen.
        SELECT inv_stock.existencia, inv_stock.pedido,
               inv_stock.valuacion_ml, inv_stock.valuacion_me
        INTO v_stock_despues
        FROM public.inv_stock
        WHERE inv_stock.id = v_salida.id_inv_stock;

        SELECT inv_stock_auxiliar.saldo
        INTO v_origen_despues
        FROM public.inv_stock_auxiliar
        WHERE inv_stock_auxiliar.id = v_salida.id_inv_stock_auxiliar;

        IF v_stock_despues.existencia IS DISTINCT FROM v_stock_antes.existencia + v_salida.sale
           OR v_stock_despues.pedido IS DISTINCT FROM
              v_stock_antes.pedido - COALESCE(v_salida.pedido, 0)
           OR v_stock_despues.valuacion_ml IS DISTINCT FROM
              v_stock_antes.valuacion_ml + v_salida.sale * COALESCE(v_salida.costo_ml, 0)
           OR v_stock_despues.valuacion_me IS DISTINCT FROM
              v_stock_antes.valuacion_me + v_salida.sale * COALESCE(v_salida.costo_me, 0)
           OR v_origen_despues.saldo IS DISTINCT FROM v_origen_antes.saldo + v_salida.sale THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING
                    message = format(
                    '<p style="font-size: 12px; font-weight:bold">No se pudo completar la devolución al almacén de la partida %s.</p>',
                        v_salida.id_doc_venta_detalle
                    ),
                    detail = format(
                        'La entrada inversa de la salida %s no restituyó correctamente existencia, pedido, valuación o saldo de origen.',
                        v_salida.id
                    ),
                    hint = 'La operación se deshizo. Solicita revisar la configuración de los movimientos de inventario.';
        END IF;
    END LOOP;

    RETURN p_id_doc_venta_encabezado;
END;
$$;