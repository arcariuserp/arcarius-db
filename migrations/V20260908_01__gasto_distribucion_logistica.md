# Distribución de gastos hacia log_planifica

Se utiliza `log_planifica` como entidad destino según la decisión del usuario. La tabla nueva `public.con_gasto_detalle_log_planifica` relaciona partidas de gasto y OT mediante `id_con_gasto_detalle`, `id_log_planifica` e `importe numeric(18,6)`. Incluye identificador propio, observaciones y fecha de registro.

Una partida de 1,000 puede distribuirse 600 a una OT y 400 a otra. Se admite distribución parcial y se rechaza cualquier asignación cuyo total exceda 1,000. La cantidad distribuida es monetaria y se expresa en la moneda de la partida. No es cantidad de mercancía ni porcentaje.

## Archivos y aplicación

- Migración: `V20260908_01__gasto_distribucion_logistica.sql`.
- Reversión: `V20260908_01__gasto_distribucion_logistica_rollback.sql`.
- Pruebas: `../tests/sql/gasto_distribucion_logistica.sql` desde la raíz del repositorio, es decir `tests/sql/gasto_distribucion_logistica.sql`.

Ejecutar la migración una sola vez en cada base de cliente, primero en pruebas. Requiere que ambas tablas padre existan en `public`. No modifica los archivos de referencia de `tables/`. La migración está en una transacción y limita a 10 segundos la espera por bloqueos; si falla, resolver la causa y volver a ejecutar la transacción completa.

La reversión se niega a continuar cuando hay asignaciones: no elimina información del usuario. No usa `CASCADE`.

## Integridad e índices

- Llaves foráneas a las dos tablas reales; no permiten borrar un padre con asignaciones.
- Una asignación por pareja partida/OT. Para cambiar su importe se utiliza `UPDATE`.
- Importe positivo y finito. Cero implica quitar la relación mediante `DELETE`.
- Trigger de relación valida altas, cambios y reasignaciones. Borrar libera el monto disponible.
- Trigger en `con_gasto_detalle` impide reducir su importe por debajo del total distribuido. Se ejecuta después de cualquier actualización para contemplar cambios hechos por otros triggers.
- El índice de la restricción UNIQUE sirve para consultar/sumar por partida. El índice adicional por `id_log_planifica` sirve para listar los gastos de una OT.
- El límite se aplica exclusivamente a esta distribución logística. La distribución a proyectos es otra dimensión analítica y no se suma nuevamente como un gasto.

## Concurrencia y compatibilidad

Antes de validar el total, la función actualiza la fila padre con `SET importe = importe`. Esto conserva el importe pero bloquea y genera una nueva versión de la fila. Las operaciones concurrentes sobre la misma partida se serializan. Al cambiar de partida se toman ambas filas en orden de ID.

El diseño usa una consulta posterior dentro de una función VOLATILE. En READ COMMITTED consulta el total después de adquirir el bloqueo; en REPEATABLE READ/SERIALIZABLE el conflicto de actualización puede exigir reintentar toda la transacción. Estas decisiones se apoyan en las reglas de [aislamiento de PostgreSQL](https://www.postgresql.org/docs/13/transaction-iso.html) y [visibilidad en triggers](https://www.postgresql.org/docs/13/trigger-datachanges.html).

Aspectos que deben verificarse por cliente:

- El UPDATE técnico dispara los triggers existentes de actualización del gasto. Revisar auditoría, reglas de estatus y efectos contables antes de desplegar. No se inspeccionó una base en ejecución.
- El rol de aplicación necesita SELECT/UPDATE sobre la partida, lectura de todas sus distribuciones y los permisos habituales de la tabla/secuencia nueva. Funciones `SECURITY INVOKER`; no se amplían privilegios automáticamente.
- Si existen políticas RLS, estas no deben ocultar distribuciones al rol que ejecuta la validación. Revisar políticas y permisos en cada cliente antes de habilitar escritura.
- No usar triggers deshabilitados ni `session_replication_role=replica` en escritura de negocio.
- Tratar `40001` (serialización) y `40P01` (interbloqueo) reintentando la transacción completa de forma acotada. Los lotes sobre distintas partidas también pueden necesitar reintento.
- No usar `INSERT ... ON CONFLICT DO UPDATE` para sustituir montos: el BEFORE INSERT valida primero como alta. Leer la asignación y usar UPDATE explícito, o INSERT si no existe; un conflicto de unicidad requiere recargar.
- No cambiar moneda/tipo de cambio de partidas ya distribuidas sin definir su tratamiento. La tabla no convierte monedas y un total por OT debe agruparse por moneda o aplicar una conversión acordada.
- `log_planifica` no documenta `id_conf_empresa` directo. No se inventa una llave de empresa; la API deberá resolver la pertenencia mediante relaciones reales antes de autorizar asignaciones.

## API y Angular pendientes

Esta entrega prepara la base de datos; no implementa aún endpoints ni pantalla de asignación.

API: listar asignaciones por partida/OT, guardar o actualizar importe, eliminar asignación y devolver importe del gasto, total distribuido y disponible. Usar `ResponseEntity<JSONObject>`, `MdlMensaje`, `DatabaseService`, `PreparedStatement`, cierre de recursos y autorización sobre ambas entidades. Los errores `23514` deben llegar como mensaje de negocio. Para reemplazar un reparto completo, reducir/eliminar primero y después aumentar/insertar dentro de una sola transacción; no guardar una distribución parcialmente fallida.

Angular: agregar sección OT en la partida, buscador por folio/ruta y captura de importe. Mostrar original/distribuido/disponible y navegación a la OT. Validar el saldo en pantalla y usar la respuesta de PostgreSQL como autoridad final. Desde la OT listar las partidas y comprobantes asociados. El vínculo con cotización y ganancia bruta estimada permanece en el plan general.

## Validación

Se revisaron tipos y llaves contra los archivos de referencia, nombres, índices, casos de actualización/borrado y reversión. No hay PostgreSQL ni psql disponibles en el entorno de esta sesión: la migración no se aplicó y las pruebas SQL no se ejecutaron.

Ejecutar el archivo de pruebas con psql y cuatro IDs de pruebas existentes: dos partidas sin distribución y dos OT distintas. El script comprueba límite exacto, sobreasignación, duplicados, edición sin doble conteo, reasignación, importes inválidos, reducción del gasto, liberación al borrar y atomicidad de INSERT múltiple. Termina con ROLLBACK; las secuencias pueden avanzar.

Si aparece `P0001: Los identificadores de prueba deben existir`, el test se detuvo en la preparación: alguno de los IDs no existe o no es visible para el usuario de esa conexión. No es un fallo del límite de distribución. Ejecutar `ROLLBACK` si la transacción quedó abortada y consultar `tests/sql/gasto_distribucion_logistica_diagnostico.sql`, que solo lee datos. Usar dos `con_gasto_detalle.id` (no IDs de encabezado) y dos `log_planifica.id` (no folios). La versión actualizada del test detalla qué parámetro falta y la base de conexión. No selecciona ni modifica automáticamente registros arbitrarios.

El archivo principal utiliza variables de **psql**. En un editor SQL que no las soporte, sustituir únicamente la sentencia `INSERT INTO prueba_gasto_ot VALUES (...)` por los cuatro IDs comprobados, en el orden `gasto, otro_gasto, ot_a, ot_b`, y omitir `\set ON_ERROR_STOP on`. Ejecutar el script completo en la misma conexión. Si ocurre un error y el editor detiene la ejecución, ejecutar `ROLLBACK` manualmente para revertir la prueba.

Prueba adicional de concurrencia en dos conexiones de una base de pruebas:

1. Preparar y confirmar una partida de 1,000 sin asignaciones.
2. Sesión A: BEGIN; insertar 600 a OT-A, dejando la transacción abierta.
3. Sesión B: BEGIN; insertar 500 a OT-B sobre la misma partida. Debe esperar.
4. Confirmar A. B debe rechazar la sobreasignación; ejecutar ROLLBACK en B. El total debe ser 600.
5. Repetir con 400 en B: ambas pueden confirmar y el total es 1,000.
6. Repetir con B en REPEATABLE READ, tomando su snapshot antes del COMMIT de A: debe producir conflicto de serialización; el reintento con 500 debe rechazar el exceso.
7. Repetir compitiendo la asignación de 600 con una reducción del gasto a 500: no deben confirmar ambas operaciones.
8. Limpiar explícitamente los datos ficticios utilizados en estas pruebas multisesión.

Las pruebas contra una base de cliente también deben comprobar el comportamiento de sus triggers previos y sus permisos reales.
