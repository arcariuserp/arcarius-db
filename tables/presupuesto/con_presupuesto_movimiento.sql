/*
  Libro auxiliar de afectaciones al presupuesto.

  Los importes se guardan siempre como valores positivos. El signo financiero
  se determina por tipo_movimiento al calcular la disponibilidad:
  - ADECUACION_ORIGEN: disminuye el presupuesto.
  - ADECUACION_DESTINO: incrementa el presupuesto.

  Un detalle de adecuacion aplicada debe generar exactamente dos registros,
  uno por cada tipo. No se eliminan ni se actualizan: una correccion se realiza
  con una adecuacion inversa para preservar la trazabilidad.
*/
create table con_presupuesto_movimiento (
    id bigserial primary key,
    id_con_presupuesto bigint not null
        constraint fk_con_presupuesto_movimiento_presupuesto
            references con_presupuesto (id),
    id_con_presupuesto_traspaso_detalle bigint not null
        constraint fk_con_presupuesto_movimiento_traspaso_detalle
            references con_presupuesto_traspaso_detalle (id),
    tipo_movimiento varchar(30) not null,
    importe_ml numeric(15,2) not null default 0.00,
    importe_me numeric(15,2) not null default 0.00,
    fecha_aplicacion timestamp not null default now(),
    observaciones text,
    constraint ck_con_presupuesto_movimiento_tipo check (
        tipo_movimiento in ('ADECUACION_ORIGEN', 'ADECUACION_DESTINO')
    ),
    constraint ck_con_presupuesto_movimiento_importes check (
        importe_ml >= 0
        and importe_me >= 0
        and (importe_ml > 0 or importe_me > 0)
    ),
    constraint uq_con_presupuesto_movimiento_detalle_tipo unique (
        id_con_presupuesto_traspaso_detalle,
        tipo_movimiento
    )
);

create index idx_con_presupuesto_movimiento_presupuesto
    on con_presupuesto_movimiento (id_con_presupuesto);

create index idx_con_presupuesto_movimiento_traspaso_detalle
    on con_presupuesto_movimiento (id_con_presupuesto_traspaso_detalle);

comment on table con_presupuesto_movimiento is
    'Movimientos aplicados de adecuaciones presupuestales; fuente de disponibilidad efectiva.';

comment on column con_presupuesto_movimiento.tipo_movimiento is
    'ADECUACION_ORIGEN disminuye; ADECUACION_DESTINO incrementa el presupuesto.';
