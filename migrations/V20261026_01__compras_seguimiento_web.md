# Seguimiento de compras web

## Alcance

- Agrega tres funciones JSONB para Documentos, detalle/SPP/pagos y Productos.
- Conserva los permisos de las funciones desktop y el alcance por empleado/departamento.
- No inserta documentos, pagos, inventario ni cuentas por pagar.
- No modifica tablas, JWT, CORS ni permisos HTTP. PostgreSQL 13 o superior.

## Despliegue

1. Respaldar las definiciones actuales de las cuatro funciones desktop con `pg_get_functiondef`.
2. Confirmar que estan instaladas las versiones de `stp_compra_listado_seguimiento`,
   `stp_compra_listado_seguimiento_detalle`, `compra.get_seguimiento_compra_solicitud_v11`
   y `compra.get_seguimiento_compra_producto_v11` incluidas en `functions/compra`.
3. Revisar y ejecutar `V20261026_01__compras_seguimiento_web.sql` en la base de cada cliente.
4. Compilar/desplegar `CtrSeguimientoCompras.java` desde ArcariusServices10.1 en NetBeans/TomEE.
5. Desplegar Angular y verificar las dos pestanas.

El script es transaccional. El preflight rechaza funciones o columnas ausentes.
No se ha ejecutado contra ninguna base de datos desde el agente.

## Relaciones y datos financieros

Tablas consultadas directamente: `doc_compra_encabezado`,
`fin_movimiento_compra_referencia` y `fin_movimiento_encabezado`.
El resto se consulta por las cuatro funciones desktop existentes.

La orden se enlaza con su tipo mediante `doc_compra_encabezado.id_doc_tipo`.
Las SPP se obtienen de `compra.get_seguimiento_compra_solicitud_v11` (relacion documental).
El pago aplicado suma `fin_movimiento_compra_referencia.importe`, relacionado por
`id_doc_compra_encabezado`, y valida el movimiento mediante
`id_fin_movimiento_encabezado = fin_movimiento_encabezado.id` y estatus 19.
Es el criterio utilizado en `functions/compra/get_proveedor_comercial.sql`.
Los importes de referencia se muestran en la moneda de la orden o SPP correspondiente.
No se suman monedas distintas, ni pagos directos con pagos de SPP.

Falta el DDL de ambas tablas financieras en `tables/finanzas`. Los nombres de columnas
se verificaron contra la funcion comercial documentada; los tipos, las llaves y la
semantica de moneda deben contrastarse con la base del cliente antes de desplegar.
No se inventan ni agregan columnas financieras.

## Cursor de productos

Se conservan atributos/divisiones dinamicos y renglones de conceptos.
Se ocultan los tres IDs internos en Angular, sin convertir el listado en editable.
La migracion corrige el filtro de recepciones canceladas en el cursor: valida el
estatus de `dce` (recepcion), no el de la orden origen.
La sustitucion exige una definicion reconocida y no reemplaza personalizaciones.
Si el cuerpo SQL difiere, el script aborta para revision manual.

## API y Angular

Nuevos GET autenticados bajo `/api/compra/seguimiento`:

- `/documentos?referencia=&historico=false`
- `/detalle/{id}?historico=false`
- `/productos?referencia=&historico=false`

Todos conservan `ResponseEntity<JSONObject>` y `MdlMensaje`, parametros enlazados,
conexion por token y cierre de ResultSet/PreparedStatement/conexion.
No cambia `/cargaLstSeguimiento`.
Angular reutiliza `/reporte/reporteCompra/{id}`, `getDocumentosConvertir/{tipo}`
y `setConversion/{id}/{tipoDestino}`; la conversion requiere confirmacion.
Estos endpoints de escritura no son llamados por las pruebas automatizadas.

## Reversion

Revertir Angular/API primero y revisar el script `_rollback.sql`.
Solo elimina las tres funciones web, sin CASCADE ni cambios de datos.
La correccion del cursor se conserva para no reintroducir el conteo de recepciones
canceladas. Para recuperar una personalizacion previa, usar el respaldo de definiciones.

## Indices

No se crean indices a ciegas. Verificar los existentes y el plan antes de recomendar:

- `fin_movimiento_compra_referencia (id_doc_compra_encabezado, id_fin_movimiento_encabezado)`.
- `doc_relacion (id_doc_compra_encabezado_origen, id_doc_compra_encabezado_destino)`.

## Pruebas SQL sugeridas

Usar documentos de prueba y empleados con/sin visibilidad; no datos productivos.

```sql
select compra.get_seguimiento_compra_documentos_web(:empleado_prueba, '', false);
select compra.get_seguimiento_compra_detalle_web(:empleado_prueba, :orden_prueba, false);
select compra.get_seguimiento_compra_productos_web(:empleado_prueba, '', false);
```

Verificar orden sin partidas/SPP, SPP sin pago, pago parcial/aplicado, moneda diferente,
orden con varias SPP (sin duplicar orden), empleado sin acceso, referencia con apostrofe,
historico, atributos dinamicos, conceptos y recepcion cancelada que no reduzca faltantes.
Comparar PDF y conversion con la ventana de documentos existente.
