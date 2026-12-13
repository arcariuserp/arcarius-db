-- Tabla: inv_stock_auxiliar
-- Módulo: Inventarios
-- Propósito: Movimientos auxiliares que actualizan las existencias consolidadas.
-- Estado: REFERENCIA PARCIAL.

create table inv_stock_auxiliar
(
    id bigserial primary key,
    id_inv_stock bigint references inv_stock(id),
    entra numeric(18, 6) default 0,
    sale numeric(18, 6) default 0,
    existencia numeric(18, 6) default 0,
    costo_ml numeric(18, 6) default 0,
    costo_me numeric(18, 6) default 0,
    saldo_ml numeric(18, 6) default 0,
    saldo_me numeric(18, 6) default 0,
    valuacion_ml numeric(18, 6) default 0,
    valuacion_me numeric(18, 6) default 0,
    ctrl_serie varchar,
    ctrl_lote varchar,
    ctrl_fecha_fabricacion date,
    ctrl_fecha_caducidad date,
    fecha_registro timestamp default now()
);
