# Seguimiento de requisiciones web

## Resumen

Replica la vista compacta de seguimiento de compras: Requisiciones, Productos
(consulta), detalle por partida origen y dos procesos distintos:

- Convertir: una requisicion completa mediante `compra.set_convierte_v11`.
- Genera Orden Compra: IDs unicos de partidas mediante `compra.set_agrupa`,
  con opcion de agrupacion por producto.

No incluye impresion. La seleccion inferior no limita la conversion completa.
Los procesos requieren confirmacion, permisos y revalidacion del saldo en servidor.

## Despliegue

1. Respaldar las definiciones de las tres funciones desktop proporcionadas.
2. Revisar y ejecutar `V20261026_02__requisiciones_seguimiento_web.sql` en la base del cliente.
3. Compilar/desplegar `CtrSeguimientoRequisiciones` y `MdlSeguimientoRequisicionProceso`
   desde ArcariusServices10.1 en NetBeans/TomEE.
4. Desplegar Angular; ruta `/compras/seguimiento-requisicion`.
5. Registrar la opcion/ruta en el menu y permisos del cliente si corresponde.

No se ejecuto SQL contra ninguna base de datos desde el agente.
El script es transaccional y compatible con PostgreSQL 13 o superior.

## Funciones y relaciones

Los listados se basan en:

- `compra.get_requisicion_seguimiento(bigint,varchar,boolean)`.
- `compra.get_requisicion_seguimiento_detalle_v11(bigint,varchar)`.
- `compra.get_seguimiento_requisicion_producto_v11(bigint,varchar,refcursor)`.

Tablas consultadas: `doc_compra_encabezado`, `doc_compra_detalle`, `doc_tipo`,
`inv_producto`, `producto_unidad_equivale_detalle`, `producto_unidad`,
`rh_empleado_doc_estatus_visible`, `doc_permiso`, `doc_tipo_conversion`,
`cfg_documento`, `doc_estatus_tipo` y `doc_compra_estatus`.
Las relaciones de detalle con las ordenes se resuelven por la funcion desktop,
que usa `doc_compra_detalle_relacion`.
No se altera ningun archivo de `tables/`, tabla, columna ni indice.

La partida seleccionable usa `doc_compra_detalle.id`, no el ID de una orden relacionada.
El wrapper consolida las relaciones en una fila por partida y conserva el arreglo
`relaciones`. Cantidad pendiente = requerido - disponible - ya ordenado, minimo cero.
Se recuperan partidas cuyas unicas ordenes relacionadas fueron canceladas.
Productos conserva conceptos y atributos dinamicos, ocultando los IDs internos.

El cursor de productos corrige el alias de cancelaciones para validar el documento
destino (`dce`) en vez de la requisicion. Una definicion personalizada no reconocida
provoca aborto para revision manual; no se reemplaza todo el cuerpo del cliente.

## Seguridad y transaccion

- Empleado obtenido del token; nunca del JSON recibido.
- Destinos restringidos por configuracion 417, permisos y, para convertir, relacion de conversion.
- Requisiciones visibles por tipo/estatus; historico solo de lectura.
- Hasta 500 requisiciones/partidas por seleccion; IDs positivos, enteros y sin duplicados.
- Partidas de generacion deben compartir proveedor, moneda y almacen.
- No se reciben cantidades arbitrarias desde Angular.
- Bloqueo de encabezados y partidas; revalidacion de pendientes antes del proceso.
- Commit solo ante ID positivo; rollback si el proceso falla o devuelve codigo no positivo.
- No hay garantia de idempotencia entre solicitudes confirmadas distintas: el tratamiento
  de ordenes en borrador y las cantidades generadas sigue siendo el de las funciones Desktop.

Faltan en el repositorio las definiciones de `set_agrupa` y `set_convierte_v11` y el DDL
completo de algunas tablas auxiliares. Las llamadas/columnas se verificaron contra
Desktop y las funciones proporcionadas, sin inventar nuevas estructuras.
El preflight usa PREPARE (sin EXECUTE del plan) para validar la resolucion de ambas
firmas antes de instalar. Revisar especialmente el tratamiento de disponible,
ordenes en borrador y agrupacion por producto en cada cliente.

## API / Angular

Nuevos endpoints autenticados en `/api/compra/seguimiento-requisicion`:

- GET `/documentos?referencia=&historico=false`.
- GET `/detalle?ids=...&historico=false`.
- GET `/productos?referencia=` (solo autorizadas pendientes, sin historico).
- GET `/destinos?modo=convertir|partidas&id=...`.
- POST `/procesar` con modo, ID de requisicion o IDs de partidas, destino y agrupacion.

`ResponseEntity<JSONObject>` con `MdlMensaje`, PreparedStatement y conexion por token.
ResultSet/PreparedStatement/conexion cerrados. JWT, SecurityConfig y CORS sin cambios.
El ID generado conserva precision bigint dentro del rango seguro de JavaScript.
Angular usa Reactive Forms por modelo, offcanvas al 80% para los documentos, ng-block-ui,
ngx-datatable 25 (`selectedChange`), i18n es/en y confirmaciones Arcarius.

## Reversion e indices

Revertir API/Angular antes de ejecutar `_rollback.sql`.
Solo elimina wrappers web; no borra ordenes generadas ni funciones desktop.
La correccion de cancelaciones se conserva para no reintroducir el error.
Para recuperar personalizaciones previas usar el respaldo, no CASCADE.

No se crean indices sin revisar planes y estructura real. Confirmar los existentes en
`doc_compra_detalle(id_doc_compra_encabezado)`, `doc_compra_detalle_relacion` (origen/destino),
`doc_compra_estatus(id_doc_compra_encabezado,id_doc_estatus)` y permisos tipo/empleado.

## Pruebas sugeridas

Con datos de prueba y usuarios con/sin acceso: una/varias requisiciones, varias ordenes
por partida, disponible en almacen, cantidad ya cubierta, cancelaciones, reautorizacion,
historico, atributos/conceptos, proveedor/moneda/almacen distintos y configuracion 417 vacia.
Verificar conversion completa frente a seleccion parcial, agrupacion activada/desactivada,
revalidacion tras cambios de saldo y rollback ante errores.
Comparar resultados y cantidades con Desktop antes de habilitar procesos en produccion.
