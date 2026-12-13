/*
funcion para procesar traspasos de inventario entre almacenes, la informacion se almancena dentro de tablas de doc_compra_*.
*/

CREATE OR REPLACE FUNCTION inventario.set_compra_traspaso_almacenes_v11(
    p_id_rh_empleado bigint,
    p_id_doc_compra_encabezado bigint
)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    Documento record;
    detalle record;
    asignacion record;
    capa_fifo record;
    salida_generada record;

    id_inv_stock_salida bigint;
    id_inv_stock_entrada bigint;
    id_insertado bigint;

    v_valuacion_ml_salida numeric;
    v_valuacion_me_salida numeric;
    v_existencia_salida numeric;

    v_valuacion_ml_entrada numeric;
    v_valuacion_me_entrada numeric;
    v_existencia_entrada numeric;

    v_cantidad_propiedades numeric;
    v_cantidad_asignada numeric;
    v_acumulado_cantidad numeric;
    v_acumulado_costo_ml numeric;
    v_acumulado_costo_me numeric;

    v_id_inv_ubicacion_destino bigint;
    v_control boolean;
BEGIN
    -- El parámetro se conserva para mantener la firma compatible con las
    -- llamadas existentes.
    PERFORM p_id_rh_empleado;

    -- Evita que dos sesiones procesen simultáneamente el mismo documento.
    PERFORM pg_advisory_xact_lock(p_id_doc_compra_encabezado);

    -- Obtiene la configuración del estatus y los almacenes del encabezado.
    SELECT
        doc_compra_estatus.id AS id_doc_compra_estatus,
        doc_estatus_tipo.traspaso,
        doc_compra_encabezado.id_inv_almacen_origen,
        doc_compra_encabezado.id_inv_almacen_destino
    INTO STRICT Documento
    FROM public.doc_compra_encabezado
    INNER JOIN public.doc_estatus_tipo
        ON doc_estatus_tipo.id_doc_tipo = doc_compra_encabezado.id_doc_tipo
        AND doc_estatus_tipo.id_doc_estatus =
            doc_compra_encabezado.id_doc_estatus
    INNER JOIN public.doc_compra_estatus
        ON doc_compra_estatus.id_doc_compra_encabezado =
            doc_compra_encabezado.id
        AND doc_compra_estatus.id_doc_estatus =
            doc_estatus_tipo.id_doc_estatus
    WHERE doc_compra_encabezado.id = p_id_doc_compra_encabezado
        AND doc_compra_encabezado.afecta_stock = true;

    IF Documento.traspaso IS DISTINCT FROM true THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE = 'El tipo de movimiento no está configurado como traspaso.';
    END IF;

    IF Documento.id_inv_almacen_origen IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE = 'El documento requiere un almacén de origen.';
    END IF;

    IF Documento.id_inv_almacen_destino IS NULL THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE = 'El documento requiere un almacén de destino.';
    END IF;

    IF Documento.id_inv_almacen_origen =
       Documento.id_inv_almacen_destino THEN
        RAISE EXCEPTION SQLSTATE 'E0002'
            USING MESSAGE = 'El almacén de origen y el de destino deben ser distintos.';
    END IF;

    -- Procesa cada detalle del documento, incluyendo productos sencillos
    -- que no tienen filas en doc_compra_detalle_propiedad_salida.
    FOR detalle IN
        SELECT
            doc_compra_detalle.id AS id_doc_compra_detalle,
            doc_compra_detalle.id_inv_producto,
            doc_compra_detalle.cantidad,
            doc_compra_detalle.id_inv_ubicacion_sale,
            doc_compra_detalle.id_inv_ubicacion_entra,
            (
                COALESCE(inv_producto.ctrl_serie, false)
                OR COALESCE(inv_producto.ctrl_lote, false)
                OR COALESCE(inv_producto.ctrl_pedimento, false)
                OR COALESCE(inv_producto.ctrl_fecha_pedimento, false)
                OR COALESCE(inv_producto.ctrl_fecha_caducidad, false)
                OR COALESCE(inv_producto.ctrl_fecha_fabricacion, false)
            ) AS control
        FROM public.doc_compra_detalle
        INNER JOIN public.inv_producto
            ON inv_producto.id = doc_compra_detalle.id_inv_producto
        WHERE doc_compra_detalle.id_doc_compra_encabezado =
              p_id_doc_compra_encabezado
        ORDER BY doc_compra_detalle.id
    LOOP
        v_control := detalle.control;

        IF detalle.cantidad IS NULL OR detalle.cantidad <= 0 THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING MESSAGE = 'La cantidad del detalle debe ser mayor que cero.';
        END IF;

        IF detalle.id_inv_ubicacion_sale IS NULL THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING MESSAGE = 'El detalle requiere una ubicación de salida.';
        END IF;

        IF detalle.id_inv_ubicacion_entra IS NULL THEN
            RAISE EXCEPTION SQLSTATE 'E0002'
                USING MESSAGE = 'El detalle requiere una ubicación de entrada.';
        END IF;

        -- Los productos controlados requieren asignaciones capturadas en la
        -- tabla de propiedades. La suma debe igualar la cantidad del detalle.
        IF v_control THEN
            SELECT COALESCE(
                SUM(doc_compra_detalle_propiedad_salida.cantidad),
                0
            )
            INTO v_cantidad_propiedades
            FROM public.doc_compra_detalle_propiedad_salida
            WHERE doc_compra_detalle_propiedad_salida.id_doc_compra_detalle =
                  detalle.id_doc_compra_detalle;

            IF v_cantidad_propiedades <> detalle.cantidad THEN
                RAISE EXCEPTION SQLSTATE 'E0002'
                    USING MESSAGE =
                        'La suma de las propiedades capturadas no coincide con la cantidad del detalle.';
            END IF;
        END IF;

        -- Crea el registro de stock para la ubicación de origen si aún no existe.
        INSERT INTO public.inv_stock (
            id_inv_producto,
            id_inv_almacen,
            id_inv_ubicacion
        )
        SELECT
            detalle.id_inv_producto,
            Documento.id_inv_almacen_origen,
            detalle.id_inv_ubicacion_sale
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.inv_stock
            WHERE inv_stock.id_inv_producto = detalle.id_inv_producto
                AND inv_stock.id_inv_almacen =
                    Documento.id_inv_almacen_origen
                AND inv_stock.id_inv_ubicacion =
                    detalle.id_inv_ubicacion_sale
        );

        -- Crea el registro de stock para la ubicación de destino si aún no existe.
        INSERT INTO public.inv_stock (
            id_inv_producto,
            id_inv_almacen,
            id_inv_ubicacion
        )
        SELECT
            detalle.id_inv_producto,
            Documento.id_inv_almacen_destino,
            detalle.id_inv_ubicacion_entra
        WHERE NOT EXISTS (
            SELECT 1
            FROM public.inv_stock
            WHERE inv_stock.id_inv_producto = detalle.id_inv_producto
                AND inv_stock.id_inv_almacen =
                    Documento.id_inv_almacen_destino
                AND inv_stock.id_inv_ubicacion =
                    detalle.id_inv_ubicacion_entra
        );

        -- Para productos controlados, cada asignación viene de la tabla de
        -- propiedades. Para productos sencillos, se genera una asignación
        -- lógica a partir del detalle, sin requerir una fila de propiedades.
        FOR asignacion IN
            SELECT
                doc_compra_detalle_propiedad_salida.id AS
                    id_doc_compra_detalle_propiedad_salida,
                doc_compra_detalle_propiedad_salida.id_inv_stock_auxiliar,
                COALESCE(
                    doc_compra_detalle_propiedad_salida.cantidad,
                    detalle.cantidad
                ) AS cantidad,
                COALESCE(
                    doc_compra_detalle_propiedad_salida.id_inv_ubicacion_entra,
                    detalle.id_inv_ubicacion_entra
                ) AS id_inv_ubicacion_destino
            FROM public.doc_compra_detalle_propiedad_salida
            WHERE v_control
                AND doc_compra_detalle_propiedad_salida.id_doc_compra_detalle =
                    detalle.id_doc_compra_detalle

            UNION ALL

            SELECT
                NULL::bigint AS id_doc_compra_detalle_propiedad_salida,
                NULL::bigint AS id_inv_stock_auxiliar,
                detalle.cantidad AS cantidad,
                detalle.id_inv_ubicacion_entra AS id_inv_ubicacion_destino
            WHERE NOT v_control

            ORDER BY id_doc_compra_detalle_propiedad_salida NULLS FIRST
        LOOP
            IF asignacion.cantidad IS NULL OR asignacion.cantidad <= 0 THEN
                RAISE EXCEPTION SQLSTATE 'E0002'
                    USING MESSAGE =
                        'La cantidad asignada para el traspaso debe ser mayor que cero.';
            END IF;

            IF asignacion.id_inv_ubicacion_destino IS NULL THEN
                RAISE EXCEPTION SQLSTATE 'E0002'
                    USING MESSAGE =
                        'No se pudo determinar la ubicación de destino del detalle.';
            END IF;

            -- Obtiene el registro de stock del destino correspondiente a
            -- la ubicación de la propiedad o, para productos sencillos,
            -- a la ubicación del detalle.
            SELECT inv_stock.id
            INTO id_inv_stock_entrada
            FROM public.inv_stock
            WHERE inv_stock.id_inv_producto = detalle.id_inv_producto
                AND inv_stock.id_inv_almacen =
                    Documento.id_inv_almacen_destino
                AND inv_stock.id_inv_ubicacion =
                    asignacion.id_inv_ubicacion_destino;

            IF id_inv_stock_entrada IS NULL THEN
                RAISE EXCEPTION SQLSTATE 'E0002'
                    USING MESSAGE =
                        'No se encontró el registro de stock del almacén destino.';
            END IF;

            -- Para productos controlados, bloquea el auxiliar específico.
            -- Para productos sencillos, bloquea las capas FIFO de la ubicación.
            IF v_control THEN
                PERFORM inv_stock_auxiliar.id
                FROM public.inv_stock_auxiliar
                WHERE inv_stock_auxiliar.id =
                      asignacion.id_inv_stock_auxiliar
                    AND inv_stock_auxiliar.id_inv_producto =
                        detalle.id_inv_producto
                    AND inv_stock_auxiliar.id_inv_almacen =
                        Documento.id_inv_almacen_origen
                    AND inv_stock_auxiliar.id_inv_ubicacion =
                        detalle.id_inv_ubicacion_sale
                    AND inv_stock_auxiliar.saldo > 0
                FOR UPDATE;
            ELSE
                PERFORM inv_stock_auxiliar.id
                FROM public.inv_stock_auxiliar
                WHERE inv_stock_auxiliar.id_inv_producto =
                      detalle.id_inv_producto
                    AND inv_stock_auxiliar.id_inv_almacen =
                        Documento.id_inv_almacen_origen
                    AND inv_stock_auxiliar.id_inv_ubicacion =
                        detalle.id_inv_ubicacion_sale
                    AND inv_stock_auxiliar.saldo > 0
                ORDER BY inv_stock_auxiliar.id
                FOR UPDATE;
            END IF;

            v_cantidad_asignada := asignacion.cantidad;
            v_acumulado_cantidad := 0;
            v_acumulado_costo_ml := 0;
            v_acumulado_costo_me := 0;

            -- Calcula la cantidad a consumir de cada capa FIFO.
            FOR capa_fifo IN
                WITH base AS (
                    SELECT
                        inv_stock_auxiliar.id,
                        inv_stock_auxiliar.id_inv_stock,
                        inv_stock_auxiliar.id_inv_producto,
                        inv_stock_auxiliar.id_inv_almacen,
                        inv_stock_auxiliar.id_inv_ubicacion,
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
                        SUM(inv_stock_auxiliar.saldo) OVER (
                            ORDER BY inv_stock_auxiliar.id
                        ) AS saldo_acum
                    FROM public.inv_stock_auxiliar
                    WHERE inv_stock_auxiliar.id_inv_producto =
                          detalle.id_inv_producto
                        AND inv_stock_auxiliar.id_inv_almacen =
                            Documento.id_inv_almacen_origen
                        AND inv_stock_auxiliar.id_inv_ubicacion =
                            detalle.id_inv_ubicacion_sale
                        AND inv_stock_auxiliar.saldo > 0
                        AND (
                            (
                                v_control
                                AND inv_stock_auxiliar.id =
                                    asignacion.id_inv_stock_auxiliar
                            )
                            OR NOT v_control
                        )
                ),
                base2 AS (
                    SELECT
                        base.*,
                        LAG(base.saldo_acum, 1, 0) OVER (
                            ORDER BY base.id
                        ) AS saldo_acum_prev
                    FROM base
                )
                SELECT
                    base2.id,
                    base2.id_inv_stock,
                    base2.id_inv_producto,
                    base2.id_inv_almacen,
                    base2.id_inv_ubicacion,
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
                    base2.saldo,
                    CASE
                        WHEN v_cantidad_asignada <= base2.saldo_acum_prev
                            THEN 0
                        WHEN v_cantidad_asignada >= base2.saldo_acum
                            THEN base2.saldo
                        ELSE v_cantidad_asignada - base2.saldo_acum_prev
                    END AS cantidad_consumir
                FROM base2
                WHERE v_cantidad_asignada > base2.saldo_acum_prev
                ORDER BY base2.id
            LOOP
                IF capa_fifo.cantidad_consumir <= 0 THEN
                    CONTINUE;
                END IF;

                -- Verifica que la capa seleccionada tenga saldo suficiente.
                IF capa_fifo.cantidad_consumir > capa_fifo.saldo THEN
                    RAISE EXCEPTION SQLSTATE 'E0002'
                        USING MESSAGE =
                            'La cantidad a traspasar excede el saldo disponible de una capa FIFO.';
                END IF;

                SELECT
                    inv_stock.id,
                    inv_stock.valuacion_ml,
                    inv_stock.valuacion_me,
                    inv_stock.existencia
                INTO STRICT
                    id_inv_stock_salida,
                    v_valuacion_ml_salida,
                    v_valuacion_me_salida,
                    v_existencia_salida
                FROM public.inv_stock
                WHERE inv_stock.id = capa_fifo.id_inv_stock;

                v_acumulado_cantidad :=
                    v_acumulado_cantidad + capa_fifo.cantidad_consumir;
                v_acumulado_costo_ml :=
                    v_acumulado_costo_ml
                    + (capa_fifo.cantidad_consumir * capa_fifo.costo_ml);
                v_acumulado_costo_me :=
                    v_acumulado_costo_me
                    + (capa_fifo.cantidad_consumir * capa_fifo.costo_me);

                -- Inserta la salida de esta capa FIFO.
                INSERT INTO public.inv_stock_auxiliar (
                    id_inv_stock_auxiliar,
                    id_inv_stock,
                    id_inv_producto,
                    id_inv_almacen,
                    id_inv_ubicacion,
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
                )
                VALUES (
                    capa_fifo.id,
                    capa_fifo.id_inv_stock,
                    capa_fifo.id_inv_producto,
                    Documento.id_inv_almacen_origen,
                    capa_fifo.id_inv_ubicacion,
                    detalle.id_doc_compra_detalle,
                    Documento.id_doc_compra_estatus,
                    capa_fifo.costo_ml,
                    capa_fifo.costo_me,
                    capa_fifo.id_fin_moneda,
                    capa_fifo.tc,
                    v_valuacion_ml_salida - v_acumulado_costo_ml,
                    v_valuacion_me_salida - v_acumulado_costo_me,
                    0,
                    capa_fifo.cantidad_consumir,
                    v_existencia_salida - v_acumulado_cantidad,
                    0,
                    capa_fifo.ctrl_lote,
                    capa_fifo.ctrl_serie,
                    capa_fifo.ctrl_pedimento,
                    capa_fifo.ctrl_fecha_caducidad,
                    capa_fifo.ctrl_fecha_fabricacion,
                    capa_fifo.ctrl_fecha_pedimento
                )
                RETURNING id INTO id_insertado;

                -- Copia al detalle del traspaso las divisiones del detalle de compra
                -- asociado con la capa FIFO que se está retirando.
                --
                -- capa_fifo.id identifica el auxiliar de origen.
                -- inv_stock_auxiliar.id_doc_compra_detalle identifica el detalle de compra
                -- que aporta las divisiones.
                -- detalle.id_doc_compra_detalle es el detalle del documento de traspaso.
                INSERT INTO public.doc_compra_detalle_division (
                    id_doc_compra_detalle,
                    id_inv_division_catalogo
                )
                SELECT DISTINCT
                    detalle.id_doc_compra_detalle,
                    doc_compra_detalle_division.id_inv_division_catalogo
                FROM public.inv_stock_auxiliar
                INNER JOIN public.doc_compra_detalle_division ON doc_compra_detalle_division.id_doc_compra_detalle = inv_stock_auxiliar.id_doc_compra_detalle
                WHERE inv_stock_auxiliar.id = capa_fifo.id
                    AND NOT EXISTS (
                        SELECT 1
                        FROM public.doc_compra_detalle_division AS division_existente
                        WHERE
                            division_existente.id_doc_compra_detalle = detalle.id_doc_compra_detalle
                            AND division_existente.id_inv_division_catalogo = doc_compra_detalle_division.id_inv_division_catalogo
                    );

                -- Toma los datos de la salida recién insertada.
                SELECT
                    inv_stock_auxiliar.id_inv_producto,
                    inv_stock_auxiliar.costo_ml,
                    inv_stock_auxiliar.costo_me,
                    inv_stock_auxiliar.id_fin_moneda,
                    inv_stock_auxiliar.tc,
                    inv_stock_auxiliar.sale,
                    inv_stock_auxiliar.ctrl_lote,
                    inv_stock_auxiliar.ctrl_serie,
                    inv_stock_auxiliar.ctrl_pedimento,
                    inv_stock_auxiliar.ctrl_fecha_caducidad,
                    inv_stock_auxiliar.ctrl_fecha_fabricacion,
                    inv_stock_auxiliar.ctrl_fecha_pedimento
                INTO STRICT salida_generada
                FROM public.inv_stock_auxiliar
                WHERE inv_stock_auxiliar.id = id_insertado;

                -- Lee la valuación y existencia actuales del destino antes de
                -- insertar esta capa, considerando las entradas anteriores.
                SELECT
                    inv_stock.valuacion_ml,
                    inv_stock.valuacion_me,
                    inv_stock.existencia
                INTO STRICT
                    v_valuacion_ml_entrada,
                    v_valuacion_me_entrada,
                    v_existencia_entrada
                FROM public.inv_stock
                WHERE inv_stock.id = id_inv_stock_entrada
                FOR UPDATE;

                -- Inserta la entrada equivalente en el almacén destino.
                INSERT INTO public.inv_stock_auxiliar (
                    id_inv_stock_auxiliar,
                    id_inv_stock,
                    id_inv_producto,
                    id_inv_almacen,
                    id_inv_ubicacion,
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
                )
                VALUES (
                    NULL,
                    id_inv_stock_entrada,
                    salida_generada.id_inv_producto,
                    Documento.id_inv_almacen_destino,
                    asignacion.id_inv_ubicacion_destino,
                    detalle.id_doc_compra_detalle,
                    Documento.id_doc_compra_estatus,
                    salida_generada.costo_ml,
                    salida_generada.costo_me,
                    salida_generada.id_fin_moneda,
                    salida_generada.tc,
                    v_valuacion_ml_entrada
                        + (salida_generada.costo_ml * salida_generada.sale),
                    v_valuacion_me_entrada
                        + (salida_generada.costo_me * salida_generada.sale),
                    salida_generada.sale,
                    0,
                    v_existencia_entrada + salida_generada.sale,
                    salida_generada.sale,
                    salida_generada.ctrl_lote,
                    salida_generada.ctrl_serie,
                    salida_generada.ctrl_pedimento,
                    salida_generada.ctrl_fecha_caducidad,
                    salida_generada.ctrl_fecha_fabricacion,
                    salida_generada.ctrl_fecha_pedimento
                );
            END LOOP;

            -- Comprueba que el FIFO haya cubierto la cantidad solicitada.
            IF v_acumulado_cantidad <> asignacion.cantidad THEN
                RAISE EXCEPTION SQLSTATE 'E0002'
                    USING MESSAGE =
                        'El saldo disponible en el almacén de origen es insuficiente para completar el traspaso.';
            END IF;
        END LOOP;
    END LOOP;

    RETURN jsonb_build_object(
        'id_doc_compra_encabezado', p_id_doc_compra_encabezado,
        'id_inv_almacen_origen', Documento.id_inv_almacen_origen,
        'id_inv_almacen_destino', Documento.id_inv_almacen_destino,
        'procesado', true
    );
END;
$$;