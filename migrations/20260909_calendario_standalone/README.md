# Calendario standalone: adaptación del listado

## Alcance

Sustituye únicamente sistema.calendario_listado(bigint,date,varchar,varchar), conservando firma, retorno JSON y campos anteriores. Añade origen/origen_id para identificar sin colisiones citas, actividades, tareas y vencimientos de licencia. Un resultado vacío ahora es [] en lugar de null.

No modifica tablas ni datos de clientes. No requiere cambios en endpoints Java. Los scripts están preparados, NO ejecutados contra ninguna base de datos.

## Fuentes y colores

- Citas propias y compartidas: crm_calendario + crm_calendario_empleado. Color de crm_prioridad.
- Actividades propias y compartidas: fecha_final e id_crm_prioridad de crm_actividad, conservando sus filtros de estatus actuales.
- Tareas: crm_proyecto_tarea y nom_registro_proyecto. Conserva la prioridad 1 que ya asignaba el listado; ahora toma su color del catálogo.
- Licencias: rh_empleado.licencia_vence, evento de todo el día, fin exclusivo al día siguiente y solo lectura. Usa prioridad 1 (ALTA en la referencia) como valor inicial; puede personalizarse en la función por cliente. Solo consulta al usuario y empleados seleccionados, igual que los otros orígenes.

La columna licencia_vence no está en el DDL mínimo de rrhh, pero fue indicada expresamente por el usuario y confirmada como java.sql.Date en rh_gestion/models/MdlExtra.java y en las consultas existentes de empleados/transporte. No se altera ese DDL de referencia.

El intervalo conserva la ventana de ±31 días del contrato existente. Las citas y tareas que comienzan antes de la ventana pero continúan dentro de ella ya no se pierden. Angular solicita el punto medio del intervalo visible, por lo que la ventana cubre el mes de 42 celdas.

## Pendiente de mantenimiento

El archivo tables/mantenimiento/mtto_orden.sql está vacío. El modelo Angular muestra fecha y fecha_entrega, pero no documenta la fecha POSIBLE de mantenimiento ni el empleado responsable. No se añadió un UNION con columnas supuestas.

Angular ya reconoce origen='mantenimiento', origen_id=<id real de la orden> y abre OrdenservicioComponent con idOrden. Para completar el SQL se necesita confirmar la tabla y columna de fecha prevista, la relación con empleado y si el evento se origina en una orden existente o en una previsión sin orden. No usar fecha_entrega como sustituto sin confirmar su significado.

## Aplicación y reversión

1. Comparar la función instalada de cada cliente con rollback.sql; preservar personalizaciones existentes.
2. Verificar que rh_empleado.licencia_vence y crm_actividad.id_crm_prioridad existen.
3. Aplicar up.sql desde las herramientas habituales del desarrollador.
4. Reversión: rollback.sql restaura la versión del archivo de referencia anterior al cambio, NO una copia automática de la función productiva de cada cliente.

Los scripts se ejecutan en transacción. No se migra información almacenada.

## Validación

Revisada estructuralmente: seis ramas UNION ALL, 25 columnas en cada una, firma y tipos de fecha compatibles con PostgreSQL 13. Falta compilación y prueba funcional contra la base real; no se inició PostgreSQL ni se hicieron consultas de negocio desde Codex.

Probar con empleados ficticios y fechas controladas:

- Sin eventos: [] y ausencia de excepciones.
- Cita propia y compartida: mismo origen/id y distintos ConferenceId; Angular reúne los participantes.
- Dos actividades distintas con Id=-2: origen_id diferente, ambas visibles.
- Colores distintos de los predeterminados en crm_prioridad: deben reflejarse en todos los eventos.
- Cita/tarea que atraviesa el inicio o final de la ventana: debe aparecer.
- Licencia que vence hoy, al final del mes y fuera del intervalo; nunca debe ser editable desde calendario.
- Empleados no seleccionados: no deben añadirse al resultado.
- Avances y estatus: conservar las acciones de sus módulos.

## Índices a evaluar

No se crean índices automáticamente. Comprobar planes con EXPLAIN antes de añadirlos: crm_calendario(id_rh_empleado,fecha_inicial), crm_calendario_empleado(id_rh_empleado,id_crm_calendario), crm_actividad(id_rh_empleado,fecha_final), crm_actividad_empleado(id_rh_empleado,id_crm_actividad). rh_empleado.id ya es clave primaria y limita la búsqueda de licencias a los empleados seleccionados.

## Riesgos de compatibilidad

La nueva función depende de la columna de licencia existente en cada cliente. Los nuevos campos son aditivos; Angular también acepta las respuestas antiguas, aunque los colores de actividades y los nuevos vencimientos requieren aplicar esta versión de la función. Se conserva la política de empleados compartidos del listado; autorización definitiva y concurrencia de modificaciones siguen siendo responsabilidad del backend existente.