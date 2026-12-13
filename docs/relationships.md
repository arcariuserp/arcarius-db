# Relaciones principales documentadas

Este archivo explica relaciones funcionales. Las restricciones técnicas definitivas deben revisarse en cada archivo SQL.

## Dashboards

```text
rpt_tablero
    1 ─── N rpt_tablero_detalle
    1 ─── N rpt_tablero_filtro

rpt_tablero_detalle
    N ─── N rpt_tablero_filtro
      mediante rpt_tablero_detalle_filtro
```

- `rpt_tablero` representa un tablero funcional, por ejemplo Ventas, Compras o Recursos Humanos.
- `rpt_tablero_detalle` representa un widget, indicador, tabla, tarjeta o gráfico.
- `rpt_tablero_filtro` define filtros disponibles para un tablero.
- `rpt_tablero_detalle_filtro` indica qué filtros afectan a cada widget.

## Seguridad

```text
ad_usuario
    N ─── 1 rh_empleado

ad_usuario
    N ─── N rpt_tablero
      relación de permisos pendiente de documentar
```

La relación exacta de permisos de tablero debe agregarse cuando se incorpore la estructura real utilizada por Arcarius.

## Ventas

```text
cliente
    1 ─── N doc_venta_encabezado

doc_tipo
    1 ─── N doc_venta_encabezado

doc_venta_encabezado
    1 ─── N doc_venta_detalle
```

## Compras

```text
proveedor
    1 ─── N doc_compra_encabezado

doc_tipo
    1 ─── N doc_compra_encabezado

doc_compra_encabezado
    1 ─── N doc_compra_detalle
```

## Inventarios

```text
inv_producto
    1 ─── N inv_stock

inv_almacen
    1 ─── N inv_stock

inv_stock
    1 ─── N inv_stock_auxiliar
```
