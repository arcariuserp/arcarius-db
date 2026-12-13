# Analizador Presupuestal — Especificación funcional y técnica

## 1. Objetivo

Crear un nuevo componente de Arcarius denominado **Analizador Presupuestal**. Su objetivo es permitir que los usuarios consulten, filtren y analicen en línea la ejecución del presupuesto contable, sin depender de reportes o archivos de Excel.

La pantalla debe comparar el presupuesto contra el consumo real, identificar partidas con riesgo o sobrepresupuesto y, posteriormente, servir como punto de entrada para las adecuaciones presupuestales: traspasos, ampliaciones y reducciones.

La primera versión debe reutilizar la lógica de información del reporte actual. No debe modificar ni sustituir los triggers o validaciones que actualmente bloquean pólizas cuando no existe presupuesto disponible.

---

## 2. Alcance de la primera versión

### Incluido

- Consulta por ejercicio presupuestal (`id_con_periodo`).
- Comparativo mensual y anual de **Presupuesto, Real y Saldo**.
- Desglose por cuenta contable y centro de costo.
- Visualización de clasificación presupuestal.
- Filtros y ordenamiento en pantalla.
- Totales visibles en la tabla.
- Semáforo de consumo presupuestal.
- Resumen ejecutivo con importes globales.
- Detalle mensual de cada cuenta.
- Acción para consultar el origen del consumo, dejando preparado el punto de integración con pólizas.

### No incluido inicialmente

- Modificar la mecánica vigente de bloqueo presupuestal.
- Generar automáticamente adecuaciones presupuestales.
- Manejo de comprometido; se incorporará cuando se defina claramente su origen funcional y se evite duplicarlo contra pólizas ya contabilizadas.
- Pronósticos financieros o inteligencia artificial.

---

## 3. Regla de cálculo obligatoria

El orden de columnas y el cálculo funcional deben permanecer así:

```text
Presupuesto | Real | Saldo
Saldo = Presupuesto − Real
```

- Saldo positivo: importe disponible.
- Saldo cero: presupuesto agotado.
- Saldo negativo: sobrepresupuesto.
- Porcentaje ejercido: `(Real / Presupuesto) * 100`.
- Si el presupuesto es cero y existe real distinto de cero, mostrar el estado **SIN PRESUPUESTO** y no intentar calcular un porcentaje numérico.

En fases posteriores, la columna **Presupuesto** representará el presupuesto vigente, una vez que existan adecuaciones autorizadas:

```text
Presupuesto vigente =
    Presupuesto inicial
  + Ampliaciones
  − Reducciones
  + Traspasos recibidos
  − Traspasos cedidos
```

---

## 4. Consulta existente: base funcional inicial

Existe un reporte SQL que ya genera el comparativo mensual de presupuesto, consumo y saldo. Recibe:

```sql
$P{id_con_periodo}::integer
```

La consulta actual:

- Obtiene los 12 meses mediante `generate_series(1, 12)`.
- Convierte `periodo.descripcion` a número de mes.
- Agrupa presupuesto desde `con_presupuesto`.
- Agrupa consumo desde `con_saldo` como `cargo - abono`.
- Relaciona ambos por ejercicio, cuenta contable, centro de costo y mes.
- Devuelve tres valores por mes: presupuesto, consumo y saldo.
- Devuelve también totales anuales.

La consulta completa proporcionada por el usuario debe conservarse como referencia y utilizarse para validar los resultados de la nueva API.

### Granularidad actual confirmada

La consulta actualmente analiza la combinación:

```text
id_con_periodo + id_con_catalogo + id_cc_catalogo + mes
```

Muestra además:

- Clasificación presupuestal.
- Cuenta contable.
- Descripción de cuenta.
- Centro de costo.

### Limitaciones identificadas que deben respetarse en Fase 1

1. **Departamento, proyecto y moneda no forman parte aún de la agrupación del query.** No deben simularse ni mezclarse en la API hasta definir la relación exacta en `con_saldo` y en los movimientos de presupuesto.
2. La clasificación se presenta como texto concatenado. Se debe revisar si una misma combinación cuenta/centro de costo puede tener varias clasificaciones; si esto es posible, la API debe retornar `id_con_presupuesto_clasifica` como dimensión real y no solo la descripción agregada.
3. El mapeo de mes depende de coincidencias en `periodo.descripcion` (`ENE`, `FEB`, etc.). Debe revisarse si existe un campo numérico, fecha inicial o secuencia de periodo que permita reemplazar este mapeo por una fuente más confiable.
4. El consumo se calcula con `cargo - abono`. Debe validarse con Contabilidad qué naturaleza de cuentas están permitidas en el presupuesto para confirmar que el signo representa correctamente un gasto/consumo.
5. La consulta parte de las dimensiones existentes en `con_presupuesto`; por tanto, una cuenta con consumo real pero sin presupuesto no aparece. La Fase 1 debe considerar una variante que permita detectar y mostrar el estado **SIN PRESUPUESTO**.

---

## 5. Diseño funcional de la pantalla

### Nombre y acceso

- Nombre de menú: **Analizador Presupuestal**.
- Módulo: Contabilidad / Presupuestos.
- Debe respetar el modelo actual de permisos de Arcarius.

### 5.1 Barra de filtros

Filtros iniciales requeridos:

| Filtro | Requerido | Comportamiento |
|---|---:|---|
| Ejercicio presupuestal | Sí | `id_con_periodo`; carga el ejercicio a analizar. |
| Clasificación presupuestal | No | Filtra la clasificación presupuestal real. |
| Centro de costo | No | Permite seleccionar uno o varios centros de costo. |
| Cuenta / descripción | No | Búsqueda parcial por cuenta o descripción. |
| Periodo de corte | Sí | Mes de análisis; opción `Ejercicio completo`. |
| Mostrar | No | Todos, con movimiento, sin movimiento, en vigilancia, sobrepresupuesto, sin presupuesto. |
| Vista | No | Mensual o acumulada al periodo de corte. |

Los filtros de departamento, proyecto y moneda deben dejarse preparados para una segunda fase, únicamente cuando su dimensión esté correctamente disponible en el presupuesto y consumo.

### 5.2 Resumen superior

Mostrar cuatro tarjetas al cargar o modificar filtros:

| Tarjeta | Cálculo |
|---|---|
| Presupuesto | Suma del presupuesto dentro del filtro y periodo seleccionado. |
| Real | Suma del consumo real dentro del filtro y periodo seleccionado. |
| Saldo | Presupuesto menos real. |
| Partidas en atención | Número de partidas en vigilancia, sobrepresupuesto o sin presupuesto. |

Agregar una barra de avance con:

```text
Presupuesto $X | Real $Y | Saldo $Z | NN.NN% ejercido
```

### 5.3 Tabla principal

La tabla es el elemento principal del componente. Debe contener un renglón final de **Totales**.

Columnas de vista acumulada:

| Clasificación | Cuenta | Descripción | Centro de costo | Presupuesto | Real | Saldo | % ejercido | Estado |
|---|---|---|---|---:|---:|---:|---:|---|

El orden monetario obligatorio es:

```text
Presupuesto → Real → Saldo
```

Características requeridas:

- Ordenamiento por cualquier columna.
- Paginación o carga virtual según el volumen de datos.
- Formato monetario del usuario/empresa.
- Importes negativos destacados sin depender solo del color.
- Fila de totales al final.
- Selección de renglón y expansión para consultar el detalle mensual.
- Acceso a acciones por renglón.

### 5.4 Vista mensual

Al expandir una partida, mostrar de enero a diciembre:

| Periodo | Presupuesto | Real | Saldo | % ejercido | Estado |
|---|---:|---:|---:|---:|---|

La vista principal puede tener un modo alternativo de matriz anual con tres columnas por mes:

```text
Enero: Presupuesto / Real / Saldo
Febrero: Presupuesto / Real / Saldo
...
Diciembre: Presupuesto / Real / Saldo
Total: Presupuesto / Real / Saldo
```

Por el ancho que requiere esta matriz, no debe ser la vista inicial. Debe usarse como modo adicional o dentro del detalle de la partida.

### 5.5 Semáforo y estados

Los porcentajes deben ser configurables; como valor inicial:

| Estado | Regla inicial | Presentación |
|---|---|---|
| Disponible | 0% a 70% ejercido | Verde |
| En vigilancia | Mayor a 70% y hasta 90% | Amarillo |
| Riesgo | Mayor a 90% y hasta 100% | Naranja/Rojo |
| Sobrepresupuesto | Saldo menor a cero | Rojo intenso |
| Sin presupuesto | Presupuesto = 0 y Real != 0 | Rojo intenso con etiqueta |

No comunicar el estado exclusivamente mediante color; incluir etiqueta de texto e ícono.

### 5.6 Acciones por partida

| Acción | Fase |
|---|---|
| Ver detalle mensual | 1 |
| Ver movimientos/pólizas que forman el real | 1, sujeto a definir la consulta de detalle |
| Ver historial presupuestal | 2 |
| Iniciar adecuación presupuestal | 2 |
| Solicitar ampliación o reducción | 2 |
| Ver partidas con posible disponibilidad para traspaso | 3 |

---

## 6. Reglas de negocio y validaciones

1. El ejercicio presupuestal es obligatorio.
2. Nunca omitir los meses sin presupuesto o sin consumo: deben mostrarse en cero cuando aplique.
3. No sumar presupuestos de distinta clasificación sin autorización explícita del filtro/agrupación.
4. No sumar una bolsa genérica con una bolsa específica de departamento/proyecto en fases futuras; antes debe existir una política formal de aplicación presupuestal.
5. El total debe calcularse sobre los importes, no como promedio de porcentajes.
6. El porcentaje total será `Real total / Presupuesto total`; proteger divisiones entre cero.
7. El consumo debe excluir movimientos no definitivos conforme a las reglas contables actuales. Confirmar el significado y estatus de los registros de `con_saldo`.
8. Las cuentas reales sin presupuesto deben aparecer en el análisis, aunque no existan en `con_presupuesto`.
9. La consulta del analizador es de lectura. No debe alterar presupuestos, saldos, pólizas ni estatus.
10. Los filtros deben respetar permisos de acceso a centro de costo, departamento, proyecto u otras dimensiones si tales restricciones existen en Arcarius.

---

## 7. Diseño sugerido de API REST

### Endpoints Fase 1

```text
GET /contabilidad/presupuestos/analizador/resumen
GET /contabilidad/presupuestos/analizador/partidas
GET /contabilidad/presupuestos/analizador/partidas/{id}/mensual
GET /contabilidad/presupuestos/analizador/partidas/{id}/consumos
```

Parámetros sugeridos para resumen y partidas:

```text
idConPeriodo              requerido
idConPresupuestoClasifica opcional
idCcCatalogo              opcional
cuenta                    opcional
descripcion               opcional
mesCorte                  opcional; 1..12
vista                     opcional; MENSUAL | ACUMULADA | ANUAL
estado                    opcional; TODOS | VIGILANCIA | RIESGO | SOBREPRESUPUESTO | SIN_PRESUPUESTO
pagina                    opcional
tamanoPagina              opcional
ordenarPor                opcional
direccion                 opcional; ASC | DESC
```

### Ejemplo de respuesta de partidas

```json
{
  "resumen": {
    "importePresupuesto": 12000.00,
    "importeReal": 8700.00,
    "importeSaldo": 3300.00,
    "porcentajeEjercido": 72.50,
    "partidasAtencion": 2
  },
  "partidas": [
    {
      "idConCatalogo": 0,
      "idCcCatalogo": 1,
      "idConPresupuestoClasifica": 1,
      "clasifica": "Gastos administrativos",
      "cuenta": "5503-0200-0013",
      "descripcion": "Papelería y Útiles",
      "centroCosto": "GENERAL",
      "importePresupuesto": 12000.00,
      "importeReal": 8700.00,
      "importeSaldo": 3300.00,
      "porcentajeEjercido": 72.50,
      "estado": "VIGILANCIA"
    }
  ],
  "totales": {
    "importePresupuesto": 12000.00,
    "importeReal": 8700.00,
    "importeSaldo": 3300.00,
    "porcentajeEjercido": 72.50
  }
}
```

### Recomendaciones para Java / API

- Usar `BigDecimal` para todos los importes y porcentajes calculados.
- No usar `double` ni `float` para cálculos monetarios.
- Validar parámetros de ordenamiento contra una lista permitida; no interpolar columnas libres en SQL.
- Aplicar paginación en servidor a la tabla principal.
- Mantener la consulta SQL en un repositorio/DAO claramente documentado.
- Separar consulta de resumen y consulta paginada de partidas si el volumen de pólizas lo requiere.
- Registrar tiempos de respuesta y revisar plan de ejecución antes de liberar a clientes con alto volumen.

---

## 8. Recomendaciones SQL para la implementación

### Mantener validación contra el reporte existente

Antes de liberar, comparar resultados de la API contra el reporte actual para el mismo `id_con_periodo`, cuenta y centro de costo.

### Ajustes recomendados al query base

1. Sustituir, si el modelo lo permite, el mapeo de `periodo.descripcion` por un número de mes o fecha de inicio/fin del periodo.
2. Incluir identificadores además de descripciones:

```text
id_con_catalogo
id_cc_catalogo
id_con_presupuesto_clasifica
```

3. Construir una base de dimensiones que incluya:

```text
partidas con presupuesto
UNION
partidas con consumo real
```

Esto permitirá detectar cuentas con real pero sin presupuesto.

4. Confirmar índices para los accesos principales:

```text
con_presupuesto(id_con_periodo, id_con_catalogo, id_cc_catalogo, id_periodo)
con_saldo(id_con_periodo, id_con_catalogo, id_cc_catalogo, id_periodo)
```

Validar los índices existentes antes de crear otros; incluir las columnas requeridas por filtros reales de la API.

5. Evitar usar una clasificación concatenada como dimensión de agrupación final si hay más de una clasificación aplicable. La clasificación debe ser parte explícita de la llave cuando el modelo de datos lo requiera.

---

## 9. Diseño Angular sugerido

El desarrollo debe ser compatible con Angular 15 y los componentes visuales existentes de Arcarius.

### Componentes propuestos

```text
presupuesto-analizador/
  presupuesto-analizador.component.ts
  presupuesto-analizador.component.html
  presupuesto-analizador.component.scss
  presupuesto-analizador.service.ts
  models/
    presupuesto-analizador-filtro.model.ts
    presupuesto-analizador-respuesta.model.ts
    presupuesto-analizador-partida.model.ts
```

### Comportamiento de interfaz

- Barra superior de filtros colapsable en pantallas pequeñas.
- Tarjetas de resumen con actualización al aplicar filtros.
- Tabla con `ngx-datatable` o el componente estándar que ya use Arcarius.
- Formato de importes y porcentajes centralizado en pipes/utilerías existentes.
- Indicadores de carga, estado vacío y error de consulta.
- Filtros aplicados visibles y botón para limpiar.
- No cargar miles de partidas en navegador sin paginación o virtualización.
- Usar `OnPush` donde sea compatible con el patrón actual del proyecto.

---

## 10. Fases posteriores

### Fase 2 — Presupuesto vigente y adecuaciones

- Crear o integrar documentos de adecuación presupuestal.
- Tipos: traspaso, ampliación y reducción.
- Flujo de estatus y autorización.
- Historial por partida presupuestal.
- Reflejar solo movimientos autorizados en el presupuesto vigente.
- Acción desde el analizador para iniciar una adecuación con cuenta y centro de costo precargados.

### Fase 3 — Hallazgos y oportunidades

- Ranking de partidas con mayor sobrepresupuesto.
- Detección de presupuesto ocioso.
- Alertas por consumo cercano al límite.
- Sugerencias de posibles partidas origen para un traspaso, sin generar movimientos automáticamente.
- Comparativo contra ejercicio anterior.

### Fase 4 — Comprometido y proyección

- Definir formalmente fuentes de compromiso: solicitud de compra, orden de compra autorizada, documento de gasto u otras.
- Evitar doble contabilización entre comprometido y póliza real.
- Mostrar, únicamente cuando esté validado:

```text
Disponible operativo = Presupuesto vigente − Real − Comprometido pendiente
```

- Proyección al cierre del ejercicio basada en comportamiento mensual.

---

## 11. Criterios de aceptación de Fase 1

1. El usuario puede seleccionar un ejercicio y consultar sus partidas presupuestales.
2. La tabla muestra cuenta, descripción, centro de costo, presupuesto, real, saldo, porcentaje y estado.
3. Las columnas monetarias conservan el orden Presupuesto, Real y Saldo.
4. El saldo negativo se identifica claramente como sobrepresupuesto.
5. Existe una fila final de totales.
6. Se pueden consultar los valores mensuales de una partida.
7. Los resultados para presupuesto, real y saldo coinciden con el reporte SQL actual en las dimensiones cubiertas.
8. El analizador muestra o identifica consumo sin presupuesto.
9. Los filtros no permiten consultar información fuera de los permisos del usuario.
10. La nueva pantalla no modifica la operación actual de presupuesto ni los triggers de bloqueo de pólizas.

---

## 12. Siguiente paso técnico

Antes de iniciar UI definitiva, realizar estas validaciones cortas:

1. Confirmar estructura y significado de `con_saldo`, especialmente el signo de `cargo - abono`.
2. Confirmar si `periodo` dispone de un orden de mes confiable distinto de su descripción.
3. Revisar cómo se relacionan departamento, proyecto y moneda tanto en `con_presupuesto` como en el consumo contable.
4. Definir la política de coincidencia entre presupuestos genéricos y presupuestos específicos.
5. Implementar primero el endpoint paginado de partidas y validarlo contra el reporte SQL.

Una vez validados esos puntos, construir la pantalla Angular sobre los endpoints, no directamente sobre una consulta de JasperReports.
