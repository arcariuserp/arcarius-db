## PROMPT COMPLETO

Actúa como desarrollador senior de Angular 15+, Java con Spring y PostgreSQL para Arcarius ERP. Debes implementar un nuevo motor de dashboards dinámicos sin romper el componente legado tablero2. Trabaja únicamente con información verificada en los proyectos del workspace y documenta cualquier dato faltante.

### 1. PROYECTOS DISPONIBLES EN EL WORKSPACE

- app.arcariuserp Arcarius Web: frontend Angular 15 o superior.
- ArcariusServices10.1 Arcarius API: backend Java con Spring Framework.
- Arcarius Database Reference: referencia versionada y controlada del esquema PostgreSQL, relaciones, consultas, funciones y convenciones de Arcarius.

Antes de proponer o implementar código, identifica las rutas reales de estos tres proyectos. No asumas nombres de carpetas internos distintos de los encontrados.

### 2. AUTORIDAD DE LA INFORMACIÓN DE BASE DE DATOS

Arcarius Database Reference es la fuente oficial disponible para comprender la base de datos durante este desarrollo. Debes consultar primero este proyecto antes de crear entidades, DTOs, repositorios, consultas, joins, migraciones o filtros relacionados con PostgreSQL.

- Leer el archivo AGENTS.md de Arcarius Database Reference y obedecer sus reglas.
- Leer README.md y los archivos de docs/, especialmente codex-instructions.md, conventions.md, modules.md, relationships.md y documentation-status.md.
- Buscar cada tabla en tables/<modulo>/<tabla>.sql antes de utilizarla.
- Revisar queries/, functions/ y views/ cuando la funcionalidad dependa de consultas o reglas existentes.
- Usar migrations/ únicamente para cambios nuevos propuestos; no tratar los archivos de tables/ como migraciones ejecutables.
- No inventar tablas, columnas, tipos de datos, llaves foráneas, funciones o relaciones que no estén documentadas.
- Si falta una estructura, detener únicamente esa parte, registrar el faltante y continuar con tareas que sí tengan información suficiente.
- Cuando una estructura esté marcada como parcial, ejemplo o no verificada, tratarla como referencia provisional y señalarlo expresamente.

### 3. REGLA PARA INFORMACIÓN FALTANTE

Cuando una tabla o columna necesaria no exista en Arcarius Database Reference, no la supongas. Debes generar un reporte claro con: objeto faltante, motivo por el que se necesita, archivo esperado dentro del proyecto de referencia y estructura mínima que el responsable de Arcarius debe proporcionar. No bloquees todo el proyecto por un faltante aislado.

```text
Ejemplo de reporte:
- Falta: tables/ventas/doc_venta_encabezado.sql
- Necesidad: validar columnas de fecha, moneda, cliente y total para el widget de ventas mensuales.
- Acción requerida: incorporar el CREATE TABLE real o una definición verificada de las columnas utilizadas.
```

### 4. CONTEXTO FUNCIONAL

- Arcarius organiza indicadores por tableros funcionales: compras, ventas, recursos humanos, inventarios, mantenimiento, finanzas y otros.
- Cada navegación abre un solo tablero y únicamente deben cargarse sus widgets.
- Cada usuario tendrá acceso solamente a determinados tableros. La validación completa puede implementarse en una fase posterior, pero la arquitectura debe incluir un punto de extensión para seguridad.
- Ya existen rpt_tablero como cabecera principal y rpt_tablero_detalle como detalle o indicador.
- El componente actual tablero2 usa Syncfusion, ECharts y Chart.js, recibe id e id2, consume /tablero/tablero2 y separa resultados en chico, mediano, grande y extendido.

### 5. OBJETIVO

Crear un nuevo componente denominado inicialmente SiTableroComponent, o DashboardViewerComponent si la convención real del repositorio lo exige, para construir tableros configurables e interactivos con filtros dinámicos similares a Power BI, adaptados a la arquitectura de Arcarius. Utilizaremos la libreria ECharts

### 6. REGLAS DE IMPLEMENTACIÓN

- No eliminar ni modificar de forma destructiva tablero2.
- No usar any salvo integraciones externas inevitables y justificadas.
- Aplicar ChangeDetectionStrategy.OnPush.
- Usar interfaces y tipos estrictos.
- Separar presentación, estado, acceso HTTP y transformación de datos.
- No concatenar valores de filtros dentro de SQL.
- No ejecutar consultas de tableros que no están abiertos.
- No recargar todos los widgets cuando cambie un filtro local o no relacionado.
- Manejar loading y error por widget.
- Mantener compatibilidad gradual con formatos existentes.
- No modificar archivos de Arcarius Database Reference para “hacer coincidir” una implementación. Si se requiere un cambio de esquema, crear una migración nueva y documentar la razón.

### 7. ESTRUCTURA ANGULAR A CREAR

```text
features/dashboards/
  pages/si-tablero/
    si-tablero.component.ts
    si-tablero.component.html
    si-tablero.component.scss
  components/dashboard-filter-bar/
  components/dashboard-grid/
  components/dashboard-widget/
  components/chart-widget/
  components/table-widget/
  components/card-widget/
  components/gauge-widget/
  services/dashboard-api.service.ts
  services/dashboard-state.service.ts
  models/dashboard.models.ts
  adapters/dashboard-chart-adapter.ts
```

Ajusta esta estructura a las convenciones reales encontradas en Arcarius Web y documenta cualquier diferencia.

### 8. MODELOS MÍNIMOS

- DashboardDefinition
- DashboardFilterDefinition
- DashboardFilterValues
- DashboardWidget
- DashboardWidgetLayout
- DashboardWidgetConfiguration
- DashboardSeries
- DashboardInteraction
- DashboardInteractionEvent
- DashboardQueryRequest
- DashboardQueryResponse
- DashboardWidgetResult

### 9. TIPOS DE FILTRO

- date
- date-range
- year
- month
- select
- multi-select
- number
- text
- boolean

### 10. COMPORTAMIENTO DE FILTROS

- El backend entrega la definición de filtros del tablero.
- Angular crea un FormGroup dinámico.
- Cada filtro contempla valor inicial, requerido, visible, orden y configuración.
- Los select y multi-select cargan opciones desde endpoints de catálogo.
- La primera versión utiliza el botón Aplicar filtros.
- Incluir Limpiar filtros y etiquetas de filtros activos.
- No emitir solicitudes en cada pulsación de teclado.
- Mantener separados los filtros globales y los filtros locales del widget.

### 11. COMPORTAMIENTO DE WIDGETS

- Cada widget declara los filtros que acepta.
- Renderizar en un grid responsive de 12 columnas.
- Un solo DashboardWidgetComponent contiene encabezado, acciones, loading, error y cuerpo.
- El renderizador interno se selecciona por tipo de widget, no duplicando HTML por tamaño.
- Tipos iniciales: column, line, pie, donut, stacked-column, combination, funnel, table, card y gauge.
- Cada widget permite configurar título, observaciones, layout, campos X/Y, series, leyenda, tooltip y colores.
- Preparar acciones de actualizar, exportar y pantalla completa.
- Usar trackBy y evitar recreaciones innecesarias.

### 12. INTERACCIONES

- filter: un clic aplica un filtro a otros widgets.
- drilldown: navegar año > trimestre > mes > día.
- detail: abrir DetalleComponent mediante NgbOffcanvas.
- navigate: abrir una ruta o recurso permitido.

No es obligatorio completar todas en la primera fase, pero los modelos y eventos deben quedar preparados.

### 13. SERVICIO DE ESTADO

DashboardStateService debe administrar la definición actual, filtros aplicados, filtros pendientes, filtros derivados de interacciones, estado por widget, selección actual, limpieza y restauración. Utiliza BehaviorSubject o Signals según la versión real; para Angular 15 puro, prefiere RxJS. Cancela solicitudes obsoletas con switchMap.

### 14. SERVICIO API

- getDashboard(id)
- getFilterOptions(dashboardId, filterId, dependentFilters)
- queryWidgets(dashboardId, request)
- refreshWidget(dashboardId, widgetId, filters)
- getUserViews, saveUserView y updateUserView como stubs o fase posterior.

### 15. CONTRATOS HTTP PROPUESTOS

```text
GET /api/tablero/DashboardViewer/{id}
GET /api/tablero/DashboardViewer/{id}/filters/{filterId}/options
POST /api/tablero/DashboardViewer/{id}/widgets/query
```

```text
{
  "widgetIds": [101, 102],
  "filters": {
    "fechaDesde": "2026-01-01",
    "fechaHasta": "2026-07-18",
    "anios": [2024, 2025, 2026],
    "idSucursal": [1, 3]
  }
}
```

### 16. BACKEND SPRING

- Crear o proponer DashboardController, DashboardService y DashboardRepository.
- Crear DTOs tipados para definición, filtros, consultas y resultados.
- Validar que el tablero existe y está activo.
- Preparar un punto de extensión para validar acceso del usuario autenticado.
- Validar que cada filtro pertenece al tablero y está permitido para el widget.
- Ejecutar consultas con NamedParameterJdbcTemplate o una abstracción segura equivalente.
- Transformar el resultado SQL al formato de series configurado.
- Manejar errores por widget sin derribar todo el tablero.
- Registrar opcionalmente la duración en rpt_tablero_ejecucion.

### 17. POSTGRESQL Y DATABASE REFERENCE

Usa rpt_tablero y rpt_tablero_detalle existentes únicamente después de verificar sus archivos reales en Arcarius Database Reference. Integra las tablas nuevas solo si están documentadas o si existe una migración aprobada:

- rpt_tablero_filtro
- rpt_tablero_detalle_filtro
- rpt_tablero_filtro_origen
- rpt_tablero_interaccion
- rpt_tablero_usuario_vista
- rpt_tablero_usuario_vista_widget
- rpt_tablero_ejecucion

- Antes de escribir una consulta, identifica y cita internamente los archivos SQL de referencia utilizados.
- Antes de generar una migración, compara tipos de datos de las llaves con las tablas reales documentadas.
- No ejecutar ALTER destructivos.
- Colocar migraciones nuevas en Arcarius Database Reference/migrations o en el mecanismo de migraciones real del backend, según las reglas encontradas; no duplicarlas sin justificación.
- Actualizar documentation-status.md solo cuando la tarea lo solicite expresamente y la estructura haya sido verificada por el responsable.

### 18. EJEMPLO FUNCIONAL OBLIGATORIO

- Filtro de rango de fechas.
- Filtro multi-select de años.
- Filtro de sucursal.
- Gráfico de ventas mensuales comparadas por año.
- Gráfico de 10 productos más vendidos.
- Tabla de clientes frecuentes.
- Tarjeta de cuentas por cobrar.

Este ejemplo solo debe conectarse a consultas reales cuando las tablas y columnas necesarias estén verificadas en Arcarius Database Reference. Si faltan, implementar contratos, mocks claramente identificados o adaptadores pendientes, sin inventar SQL productivo.

### 19. RENDIMIENTO

- Cargar solo el tablero solicitado.
- Consultar solo widgets visibles y afectados.
- Permitir cache_segundos por widget.
- Limitar y paginar tablas.
- Cancelar solicitudes anteriores.
- No bloquear todo el tablero por un widget lento.
- Registrar executionTimeMs.

### 20. PRUEBAS

- Construcción del formulario dinámico.
- Serialización de filtros.
- Selección de widgets afectados.
- Transformación de datos a series.
- Manejo de error individual.
- Limpieza y restauración de filtros.
- Rechazo de filtros no permitidos.
- Parámetros SQL seguros.
- Acceso a tablero inexistente o inactivo.
- Respuesta parcial cuando falla un widget.

### 21. CRITERIOS DE ACEPTACIÓN

- Abrir ventas no ejecuta compras, RH ni inventarios.
- Los filtros se generan desde configuración de base de datos.
- Agregar un año genera otra serie sin editar Angular.
- Cada widget muestra su propio loading y error.
- El HTML no repite todos los tipos de gráfico por cada medida.
- Los requests y responses están tipados.
- No hay concatenación insegura de valores en SQL.
- tablero2 sigue funcionando.
- La solución queda preparada para permisos por usuario y vistas guardadas.
- El código compila e incluye pruebas y documentación breve.
- Cada tabla o columna utilizada por el backend puede rastrearse a un archivo de Arcarius Database Reference o a una migración nueva.
- No se introducen supuestos silenciosos sobre el esquema.

### 22. FORMA DE TRABAJO OBLIGATORIA

- Inspecciona primero los tres proyectos del workspace.
- Lee AGENTS.md en cada proyecto donde exista, dando prioridad al más específico por carpeta.
- Entrega un diagnóstico inicial con estructura real, dependencias, componentes existentes y archivos de base de datos disponibles.
- Construye una matriz de dependencias que relacione widget, endpoint, servicio, tabla, columnas y archivo de referencia.
- Divide el trabajo en tareas pequeñas y verificables.
- Implementa primero modelos, servicio API, servicio de estado y componente contenedor. Utilizar controlador DashboardViewer.
- Después implementa filtros y widgets reutilizables.
- Integra el tablero de demostración únicamente con información verificada.
- Ejecuta lint, build y pruebas disponibles.
- No inventes endpoints ni columnas; registra los faltantes.
- Al finalizar, entrega archivos creados o modificados, decisiones, faltantes de Database Reference, migraciones propuestas y pasos de validación.

### 23. PRIMERA RESPUESTA ESPERADA DE CODEX

Antes de modificar código, responde con un diagnóstico breve que incluya:

- Rutas reales de Arcarius Web, Arcarius API y Arcarius Database Reference.
- Archivos AGENTS.md e instrucciones detectadas.
- Componentes y endpoints actuales relacionados con tablero2.
- Tablas de dashboard disponibles y su estado de documentación.
- Tablas faltantes para el ejemplo de ventas.
- Plan por fases con archivos estimados a crear o modificar.
- Riesgos o inconsistencias encontradas.

Después del diagnóstico, comienza la implementación sin esperar confirmación, salvo que exista un riesgo destructivo o una decisión de negocio imposible de inferir.
