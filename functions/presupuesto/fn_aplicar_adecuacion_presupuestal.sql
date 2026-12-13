/*
  Aplica una adecuacion presupuestal previamente autorizada.

  Esta funcion se invoca desde la configuracion doc_estatus_tipo.funcion del
  estatus APLICADA para el id_doc_tipo 1127:
      contabilidad.fn_aplicar_adecuacion_presupuestal(@id)

  Cada detalle genera dos movimientos inmutables: una salida del origen y una
  entrada al destino. Si cualquier validacion falla, la excepcion revierte el
  cambio de estatus y todos los movimientos de la transaccion.
*/
create or replace function contabilidad.fn_aplicar_adecuacion_presupuestal(
    p_id_con_presupuesto_traspaso bigint
) returns boolean
language plpgsql
as $$
declare
    v_detalle record;
    v_documento record;
    v_movimiento_ml numeric;
    v_movimiento_me numeric;
    v_real_ml numeric;
    v_real_me numeric;
    v_disponible_ml numeric;
    v_disponible_me numeric;
    v_detalles integer;
begin
    select id, fecha, observaciones
    into v_documento
    from con_presupuesto_traspaso
    where id = p_id_con_presupuesto_traspaso;

    if not found then
        raise exception 'No existe la adecuacion presupuestal %.', p_id_con_presupuesto_traspaso;
    end if;

    select count(*)
    into v_detalles
    from con_presupuesto_traspaso_detalle
    where id_con_presupuesto_traspaso = p_id_con_presupuesto_traspaso;

    if v_detalles = 0 then
        raise exception 'La adecuacion presupuestal % no tiene detalles.', p_id_con_presupuesto_traspaso;
    end if;

    -- Bloqueo ordenado para evitar que dos adecuaciones dispongan del mismo saldo.
    perform 1
    from con_presupuesto presupuesto
    where presupuesto.id in (
        select id_con_presupuesto_origen
        from con_presupuesto_traspaso_detalle
        where id_con_presupuesto_traspaso = p_id_con_presupuesto_traspaso
        union
        select id_con_presupuesto_destino
        from con_presupuesto_traspaso_detalle
        where id_con_presupuesto_traspaso = p_id_con_presupuesto_traspaso
    )
    order by presupuesto.id
    for update;

    for v_detalle in
        select detalle.id,
               detalle.id_con_presupuesto_origen,
               detalle.id_con_presupuesto_destino,
               coalesce(detalle.importe_ml, 0)::numeric importe_ml,
               coalesce(detalle.importe_me, 0)::numeric importe_me,
               detalle.observaciones,
               origen.id_con_periodo id_con_periodo_origen,
               origen.id_periodo id_periodo_origen,
               origen.id_cc_catalogo id_cc_catalogo_origen,
               origen.id_con_catalogo id_con_catalogo_origen,
               origen.id_fin_moneda id_fin_moneda_origen,
               coalesce(origen.importe_ml, 0)::numeric presupuesto_ml_origen,
               coalesce(origen.importe_me, 0)::numeric presupuesto_me_origen,
               destino.id_con_periodo id_con_periodo_destino,
               destino.id_fin_moneda id_fin_moneda_destino
        from con_presupuesto_traspaso_detalle detalle
        inner join con_presupuesto origen on origen.id = detalle.id_con_presupuesto_origen
        inner join con_presupuesto destino on destino.id = detalle.id_con_presupuesto_destino
        where detalle.id_con_presupuesto_traspaso = p_id_con_presupuesto_traspaso
        order by detalle.id
    loop
        if v_detalle.id_con_presupuesto_origen = v_detalle.id_con_presupuesto_destino then
            raise exception 'El detalle % tiene el mismo presupuesto como origen y destino.', v_detalle.id;
        end if;

        if v_detalle.id_con_periodo_origen <> v_detalle.id_con_periodo_destino then
            raise exception 'El detalle % intenta traspasar entre ejercicios distintos.', v_detalle.id;
        end if;

        if v_detalle.id_fin_moneda_origen is distinct from v_detalle.id_fin_moneda_destino then
            raise exception 'El detalle % tiene presupuestos con monedas distintas.', v_detalle.id;
        end if;

        if v_detalle.importe_ml < 0 or v_detalle.importe_me < 0
           or (v_detalle.importe_ml = 0 and v_detalle.importe_me = 0) then
            raise exception 'El detalle % debe tener un importe ML o ME mayor a cero.', v_detalle.id;
        end if;

        if exists (
            select 1
            from con_presupuesto_movimiento movimiento
            where movimiento.id_con_presupuesto_traspaso_detalle = v_detalle.id
        ) then
            raise exception 'El detalle % ya fue aplicado previamente.', v_detalle.id;
        end if;

        select coalesce(sum(case
                    when movimiento.tipo_movimiento = 'ADECUACION_DESTINO' then movimiento.importe_ml
                    else -movimiento.importe_ml
                end), 0),
               coalesce(sum(case
                    when movimiento.tipo_movimiento = 'ADECUACION_DESTINO' then movimiento.importe_me
                    else -movimiento.importe_me
                end), 0)
        into v_movimiento_ml, v_movimiento_me
        from con_presupuesto_movimiento movimiento
        where movimiento.id_con_presupuesto = v_detalle.id_con_presupuesto_origen;

        -- El consumo real se toma de polizas, igual que el Analizador Presupuestal.
        select coalesce(sum(coalesce(poliza_detalle.cargo, 0) - coalesce(poliza_detalle.abono, 0)), 0),
               coalesce(sum(coalesce(poliza_detalle.cargo_me, 0) - coalesce(poliza_detalle.abono_me, 0)), 0)
        into v_real_ml, v_real_me
        from con_poliza_detalle poliza_detalle
        inner join con_poliza_encabezado poliza on poliza.id = poliza_detalle.id_con_poliza_encabezado
        inner join con_periodo ejercicio on ejercicio.id = v_detalle.id_con_periodo_origen
        where poliza_detalle.id_con_catalogo = v_detalle.id_con_catalogo_origen
          and coalesce(poliza_detalle.id_cc_catalogo, poliza.id_cc_catalogo) = v_detalle.id_cc_catalogo_origen
          and poliza.id_periodo = v_detalle.id_periodo_origen
          and extract(year from poliza.fecha) = ejercicio.ejercicio::integer;

        v_disponible_ml := v_detalle.presupuesto_ml_origen + v_movimiento_ml - v_real_ml;
        v_disponible_me := v_detalle.presupuesto_me_origen + v_movimiento_me - v_real_me;

        if v_detalle.importe_ml > v_disponible_ml or v_detalle.importe_me > v_disponible_me then
            raise exception using
                errcode = 'E0002',
                message = format(
                    'El presupuesto origen del detalle %s no tiene saldo disponible suficiente. Disponible ML: %s; solicitado ML: %s. Disponible ME: %s; solicitado ME: %s.',
                    v_detalle.id, v_disponible_ml, v_detalle.importe_ml, v_disponible_me, v_detalle.importe_me
                ),
                hint = 'Reduce el importe de la adecuacion o selecciona otro presupuesto de origen.';
        end if;

        insert into con_presupuesto_movimiento (
            id_con_presupuesto, id_con_presupuesto_traspaso_detalle,
            tipo_movimiento, importe_ml, importe_me, fecha_aplicacion, observaciones
        ) values (
            v_detalle.id_con_presupuesto_origen, v_detalle.id,
            'ADECUACION_ORIGEN', v_detalle.importe_ml, v_detalle.importe_me,
            coalesce(v_documento.fecha::timestamp, now()), coalesce(v_detalle.observaciones, v_documento.observaciones)
        ), (
            v_detalle.id_con_presupuesto_destino, v_detalle.id,
            'ADECUACION_DESTINO', v_detalle.importe_ml, v_detalle.importe_me,
            coalesce(v_documento.fecha::timestamp, now()), coalesce(v_detalle.observaciones, v_documento.observaciones)
        );
    end loop;

    return true;
end;
$$;
