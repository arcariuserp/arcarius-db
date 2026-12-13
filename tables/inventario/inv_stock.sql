/*
nombre: inv_stock

Propósito:

Existencias consolidadas por producto, almacén y ubicación.
REFERENCIA PARCIAL basada en estructuras de uso frecuente.

Módulo:

Inventarios.

Relaciones principales:

- inv_producto.
- inv_almacen.
- inv_ubicacion.
- Movimientos detallados en inv_stock_auxiliar.

Reglas de negocio:

- La combinación de producto, almacén y ubicación debe ser única.
- La existencia se actualiza a partir de los movimientos correspondientes.
- Antes de ajustar saldos, revisar el movimiento de origen.

Objetos relacionados:

- inv_stock_auxiliar.
- Triggers de actualización de existencias.
- Funciones de entradas y salidas de almacén.

Consultas de diagnóstico:

Consulta para revisar existencia por producto y almacén.

Procedencia y validación:

- Versión de Arcarius: 11.0.
- Última revisión: 2026-11-30.
- Responsable: Jose Angeles.
- Estado: validado

*/

create table inv_stock
(
    id bigserial primary key,
    id_inv_producto bigint not null,
    id_inv_almacen bigint not null,
    id_inv_ubicacion bigint,
    existencia numeric(18, 6) default 0,
    pedido numeric(18, 6) default 0,
    produccion numeric(18, 6) default 0,
    preparado numeric(18, 6) default 0,
    consignacion numeric(18, 6) default 0,
    backorder numeric(18, 6) default 0,
    valuacion_ml numeric(18, 6) default 0,
    valuacion_me numeric(18, 6) default 0,
    unique (id_inv_producto, id_inv_almacen, id_inv_ubicacion)
);
