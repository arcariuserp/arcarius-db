# Especificación funcional y técnica

## Ampliación de cotizaciones técnicas en SD Ventas — Componente Documento

**Estado:** Propuesta para desarrollo  
**Alcance inicial:** Cotizaciones técnico-comerciales y propuestas de proyecto  
**Componente a ampliar:** `Documento` de SD Ventas  
**Plataformas involucradas:** Angular Web, API Java REST, PostgreSQL (incluido almacenamiento `bytea`) y JasperReports

---

## 1. Instrucción principal para desarrollo

Implementar esta funcionalidad **dentro del componente existente `Documento` de SD Ventas**. No crear un módulo de ventas paralelo, otro flujo de cotización ni tablas que dupliquen la información financiera-comercial ya existente.

La cotización actual continuará siendo el documento maestro:

- `doc_venta_encabezado`: cliente/contacto, fecha, moneda, tipo de cambio, vendedor, vigencia, estatus, totales y demás datos generales.
- `doc_venta_detalle`: partidas, productos o servicios, cantidades, precios, descuentos, impuestos e importes.

La nueva funcionalidad será una pestaña o sección llamada **Propuesta técnica** dentro de la misma ventana de Documento/Cotización. Su función es ampliar la presentación formal de la cotización con texto, alcances, fichas técnicas, imágenes, anexos, condiciones comerciales y control de revisiones.

> Regla central: los importes, impuestos, descuentos y partidas de la propuesta se obtienen de las tablas de venta existentes. Nunca deberán mantenerse manualmente en dos lugares ni existir una segunda fuente de verdad.

> Regla de estatus: el único estatus que controla la cotización es el ya registrado en `doc_venta_encabezado`. La propuesta técnica no tendrá catálogo, campo, flujo, autorización ni permiso de estatus propio. Debe sujetarse por completo a la configuración vigente de `doc_estatus`, `doc_estatus_tipo`, `doc_estatus_previo` y permisos por usuario que ya usa Documento en cada empresa.

> Regla de identidad: `id_doc_venta_encabezado` es el identificador maestro de toda la funcionalidad. Cada entidad nueva de propuesta deberá poder relacionarse, directa o indirectamente, con ese ID; no debe existir un encabezado alterno de cotización.

---

## 2. Objetivo funcional

Permitir que una cotización de venta se emita también como una propuesta técnico-comercial profesional para proyectos, ingeniería, fabricación, servicios especializados o equipos configurados.

El documento deberá soportar, entre otros:

- Portada/encabezado con información comercial existente.
- Introducción y descripción del proyecto.
- Tabla automática de partidas e importes.
- Alcances, exclusiones, garantías, normas y responsabilidades.
- Fichas técnicas por partida.
- Imágenes de referencia, planos, diseños y anexos.
- Condiciones de pago por hitos.
- Versiones formales de propuesta: `Rev. 00`, `Rev. 01`, etc.
- Generación de PDF y conservación de la versión exacta enviada.

El caso de referencia es una propuesta de fabricación de equipos que contiene dos partidas económicas, especificaciones técnicas independientes por equipo, imágenes, tabla de boquillas, tiempos de entrega, exclusiones, garantía y un calendario porcentual de pagos.

---

## 3. Alcance de la primera fase

### Incluido

1. Nueva pestaña **Propuesta técnica** en Documento cuando el documento sea una cotización de venta.
2. Selección de plantilla de propuesta.
3. Secciones editables de texto enriquecido.
4. Tabla de propuesta económica alimentada desde `doc_venta_detalle`.
5. Carga y ordenamiento de imágenes/anexos asociados a la propuesta.
6. Condiciones de pago por porcentaje o importe.
7. Generación de PDF con número de revisión.
8. Historial de versiones, emisión y envío.
9. Respeto del flujo de estatus y permisos existente de Documento.

### Fuera de alcance inicial

- Firma electrónica externa.
- Portal público de aceptación por el cliente.
- Generación automática de proyecto, orden de venta o cobranza al aceptar.
- Constructor visual libre tipo Word/Canva con posicionamiento absoluto.
- Edición directa del PDF ya emitido.

Estos elementos quedan previstos para fases posteriores.

---

## 4. Experiencia dentro del componente Documento

Mantener la estructura actual de Documento. El funcionamiento que hoy está en producción no debe moverse, rediseñarse, dividirse ni cambiar de flujo. Se agregará una segunda pestaña, sin alterar la primera.

### Estructura de pestañas requerida

1. **Documento**: concentrará exactamente todo lo que hoy existe y funciona en producción: encabezado, partidas, impuestos, totales, observaciones, archivos, estatus, conversiones, facturación, timbrado y demás controles actuales. Mantener el comportamiento actual.
2. **Propuesta técnica** *(nueva)*: concentrará toda la funcionalidad nueva, incluida su propia sección de historial de revisiones y PDFs generados.

La pestaña **Propuesta técnica** deberá mostrarse únicamente en los tipos de documento configurados como cotización de venta. Estará disponible visualmente para todos esos usuarios, pero será opcional: los clientes que realicen cotizaciones simples seguirán trabajando en la pestaña Documento sin cambio alguno. Si el documento no tiene una propuesta creada, la nueva pestaña mostrará la acción **Crear propuesta técnica**.

### Contenido de la pestaña

Encabezado compacto:

- Plantilla.
- Tipo de propuesta: Comercial, Técnico-comercial, Proyecto.
- Título y asunto.
- Revisión actual.
- Fecha de emisión.
- Responsable.
- Estatus actual de la cotización, únicamente como consulta, obtenido desde `doc_venta_encabezado`.
- Acciones: Vista previa, Guardar borrador, Emitir PDF y Enviar por correo.

Navegación lateral o superior de secciones:

- Introducción.
- Propuesta económica.
- Alcances.
- Especificaciones por partida.
- Imágenes y anexos.
- Entrega.
- Exclusiones.
- Condiciones comerciales.
- Garantía y condiciones generales.
- Cierre/firma.

No reemplazar el área de Partidas actual. La sección Propuesta económica debe ser una vista derivada de las partidas existentes.

La nueva pestaña no debe ofrecer controles para cambiar el estatus. El cambio de estatus seguirá realizándose exclusivamente por los controles actuales de Documento, con sus validaciones de transición y permisos configurados para cada cliente.

---

## 5. Reglas funcionales esenciales

### 5.1 Fuente de datos

- `id_doc_venta_encabezado`, cliente, contacto, moneda, tipo de cambio, fecha, vigencia, vendedor, proyecto/oportunidad, estatus y totales: documento de venta existente.
- Partidas, precios, descuentos, impuestos e importes: detalle de venta existente.
- Textos, secciones, fichas técnicas, imágenes, anexos y condiciones de pago: entidades nuevas de propuesta técnica.

### 5.2 Sincronización de partidas

- La propuesta mostrará solo las partidas vigentes de la cotización.
- Al cambiar cantidad, precio, descuento, impuesto, producto o descripción de `doc_venta_detalle`, la tabla económica de la propuesta deberá reflejar el cambio inmediatamente en modo borrador.
- Las fichas técnicas se ligarán a la partida mediante `id_doc_venta_detalle`.
- No duplicar precio unitario, descuento, subtotal, impuesto ni total en tablas nuevas.
- Si una cotización ya tiene una propuesta emitida y las partidas cambian, marcar la propuesta como **requiere nueva revisión**; el PDF emitido anterior permanecerá intacto.

### 5.3 Versionamiento

- El contenido editable pertenece a la revisión de trabajo (borrador).
- Al emitir, crear una nueva versión inmutable y guardar su PDF generado.
- Formato de revisión: `Rev. 00`, `Rev. 01`, `Rev. 02`.
- No permitir sobrescribir ni eliminar una versión emitida.
- Toda edición posterior a una emisión debe solicitar crear la siguiente revisión antes de volver a emitir.

### 5.4 Integración obligatoria con el flujo de estatus existente

No crear un catálogo de estados para propuesta técnica, no agregar un `id_doc_estatus` en tablas nuevas y no programar transiciones de estado nuevas.

- El estatus vigente se consulta exclusivamente desde `doc_venta_encabezado.id_doc_estatus` (o la columna equivalente confirmada en la estructura real).
- El catálogo de estatus, su asociación por tipo de documento y las transiciones permitidas continuarán usando las tablas y la lógica actual de Arcarius: `doc_estatus`, `doc_estatus_tipo`, `doc_estatus_previo` y controles de permisos del empleado.
- Los casos como `Edición → Solicitado → Autorizado → Convertida`, una o varias autorizaciones, y las reglas por importe/descuento se resolverán con la configuración actual de cada cliente; esta mejora no debe imponer una secuencia.
- Los permisos para asignar estados seguirán tomándose de la configuración existente, por ejemplo `rh_empleado_doc_estatus`, o de su mecanismo real validado durante el descubrimiento técnico.
- La generación o envío de una propuesta puede validar el estatus actual **solo si la configuración de ese cliente así lo requiere**, pero esta funcionalidad no debe crear ni modificar reglas de autorización.
- El historial de revisiones de PDF no es un estatus de documento: es una bitácora técnica interna de la propuesta.

---

## 6. Modelo de datos propuesto

### 6.1 Principios de diseño

- Conservar `doc_venta_encabezado` y `doc_venta_detalle` como núcleo de la cotización; `id_doc_venta_encabezado` será la llave maestra de relación.
- Crear tablas complementarias en el esquema funcional existente del proyecto, respetando las convenciones reales de Arcarius.
- Usar `bigserial` / `bigint` para mantener consistencia con las tablas actuales.
- Usar `jsonb` únicamente para contenido enriquecido, configuraciones flexibles o snapshots; no guardar entidades financieras en JSON.
- Aplicar FKs, `CHECK`, índices y auditoría conforme a los patrones existentes del sistema.
- Almacenar imágenes, anexos y PDFs en PostgreSQL usando `bytea`, de acuerdo con el patrón operativo solicitado; no depender de MinIO/S3 para esta funcionalidad.
- Confirmar antes de ejecutar los nombres definitivos de tipos de documento, usuarios, tablas de archivos y columnas actuales de estatus.

### 6.2 Tablas nuevas

#### A. `doc_venta_propuesta`

Una propuesta activa por cotización de venta. Contiene los datos generales editables que complementan el documento.

```sql
create table doc_venta_propuesta
(
    id bigserial primary key,
    id_doc_venta_encabezado bigint not null
        references doc_venta_encabezado,
    id_doc_venta_propuesta_plantilla bigint,
    tipo varchar(30) not null default 'TECNICO_COMERCIAL',
    titulo varchar(500),
    asunto varchar(500),
    revision_actual integer not null default 0,
    fecha_emision timestamp,
    fecha_vigencia date,
    id_rh_empleado_responsable bigint
        references rh_empleado,
    observaciones varchar,
    fecha_registro timestamp not null default now(),
    id_rh_empleado_registro bigint
        references rh_empleado,
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint
        references rh_empleado,
    constraint uq_doc_venta_propuesta_encabezado
        unique (id_doc_venta_encabezado),
    constraint ck_doc_venta_propuesta_tipo
        check (tipo in ('COMERCIAL', 'TECNICO_COMERCIAL', 'PROYECTO'))
);

```

> Esta tabla no contiene estatus. El flujo, permisos y transiciones se consultan desde el documento de venta existente y nunca se duplican en la propuesta.

#### B. `doc_venta_propuesta_seccion`

Contenido y orden de las secciones de la propuesta. El contenido enriquecido debe conservarse en JSONB de bloques; puede generarse HTML sanitizado solo como representación o preview.

```sql
create table doc_venta_propuesta_seccion
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references doc_venta_propuesta on delete cascade,
    codigo varchar(60) not null,
    titulo varchar(300) not null,
    orden integer not null,
    visible boolean not null default true,
    obligatorio boolean not null default false,
    contenido jsonb,
    fecha_registro timestamp not null default now(),
    id_rh_empleado_registro bigint
        references rh_empleado,
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint
        references rh_empleado,
    constraint uq_doc_venta_propuesta_seccion_codigo
        unique (id_doc_venta_propuesta, codigo),
    constraint uq_doc_venta_propuesta_seccion_orden
        unique (id_doc_venta_propuesta, orden)
);

create index ix_doc_venta_propuesta_seccion_propuesta
    on doc_venta_propuesta_seccion (id_doc_venta_propuesta, orden);
```

Códigos iniciales sugeridos: `INTRODUCCION`, `ALCANCES`, `ENTREGA`, `EXCLUSIONES`, `ADICIONALES`, `NORMAS`, `GARANTIA`, `CONDICIONES_COMERCIALES`, `RESPONSABILIDADES_CLIENTE`, `CONFIDENCIALIDAD`, `CIERRE`.

#### C. `doc_venta_detalle_propuesta`

Configuración documental por partida. No almacenar duplicados de importe, cantidad o impuesto.

```sql
create table doc_venta_detalle_propuesta
(
    id bigserial primary key,
    id_doc_venta_detalle bigint not null
        references doc_venta_detalle on delete cascade,
    titulo varchar(500),
    orden integer not null default 1,
    incluir_en_propuesta boolean not null default true,
    incluir_ficha_tecnica boolean not null default false,
    descripcion_tecnica jsonb,
    fecha_registro timestamp not null default now(),
    id_rh_empleado_registro bigint
        references rh_empleado,
    fecha_modificacion timestamp,
    id_rh_empleado_modificacion bigint
        references rh_empleado,
    constraint uq_doc_venta_detalle_propuesta_detalle
        unique (id_doc_venta_detalle)
);
```

#### D. `doc_venta_detalle_propuesta_especificacion`

Ficha técnica abierta por partida, adecuada para equipos, ingeniería o servicios complejos.

```sql
create table doc_venta_detalle_propuesta_especificacion
(
    id bigserial primary key,
    id_doc_venta_detalle_propuesta bigint not null
        references doc_venta_detalle_propuesta on delete cascade,
    seccion varchar(200),
    campo varchar(250) not null,
    valor varchar not null,
    unidad varchar(80),
    orden integer not null default 1,
    fecha_registro timestamp not null default now(),
    id_rh_empleado_registro bigint
        references rh_empleado,
    constraint uq_doc_venta_detalle_propuesta_especificacion
        unique (id_doc_venta_detalle_propuesta, seccion, campo)
);

create index ix_doc_venta_detalle_propuesta_especificacion
    on doc_venta_detalle_propuesta_especificacion
    (id_doc_venta_detalle_propuesta, orden);
```

Ejemplos de campos: modelo, TAG, presión de diseño, temperatura, dimensiones, peso, espesor, norma, material, recubrimiento, alcance de suministro.

#### E. `doc_venta_propuesta_condicion_pago`

Calendario de cobranza propuesto. Será la fuente para una futura conversión a condiciones de pago/anticipos, pero en esta fase no sustituye procesos financieros actuales.

```sql
create table doc_venta_propuesta_condicion_pago
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references doc_venta_propuesta on delete cascade,
    descripcion varchar(500) not null,
    porcentaje numeric(7,4),
    importe numeric(18,6),
    orden integer not null,
    observaciones varchar,
    constraint uq_doc_venta_propuesta_condicion_pago_orden
        unique (id_doc_venta_propuesta, orden),
    constraint ck_doc_venta_propuesta_condicion_pago_valor
        check (porcentaje is not null or importe is not null),
    constraint ck_doc_venta_propuesta_condicion_pago_porcentaje
        check (porcentaje is null or porcentaje > 0 and porcentaje <= 100),
    constraint ck_doc_venta_propuesta_condicion_pago_importe
        check (importe is null or importe > 0)
);
```

Validar en API que el porcentaje total sea 100 cuando el esquema se defina por porcentaje; si se usan importes, validar contra el total vigente del documento.

#### F. `doc_venta_propuesta_archivo`

Vincula imágenes, planos, anexos y el PDF de una revisión. Los archivos deberán almacenarse directamente en PostgreSQL mediante `bytea`.

```sql
create table doc_venta_propuesta_archivo
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references doc_venta_propuesta on delete cascade,
    id_doc_venta_detalle bigint
        references doc_venta_detalle,
    id_doc_venta_propuesta_version bigint,
    tipo varchar(30) not null,
    nombre_archivo varchar(500) not null,
    mime_type varchar(150) not null,
    extension varchar(30),
    tamanio_bytes bigint not null,
    archivo bytea not null,
    hash_archivo varchar(128),
    orden integer not null default 1,
    visible_en_pdf boolean not null default true,
    fecha_registro timestamp not null default now(),
    id_rh_empleado_registro bigint
        references rh_empleado,
    constraint ck_doc_venta_propuesta_archivo_tipo
        check (tipo in ('IMAGEN', 'PLANO', 'ANEXO', 'PDF_EMITIDO'))
);

create index ix_doc_venta_propuesta_archivo_propuesta
    on doc_venta_propuesta_archivo (id_doc_venta_propuesta, orden);
```

Agregar posteriormente la FK de `id_doc_venta_propuesta_version` después de crear la tabla de versiones, o declarar la tabla de versiones antes.

#### G. `doc_venta_propuesta_version`

Snapshot inmutable de cada documento emitido. Debe almacenar el JSON de generación; el PDF resultante se almacena como archivo `bytea` en `doc_venta_propuesta_archivo`, ligado a esta versión.

```sql
create table doc_venta_propuesta_version
(
    id bigserial primary key,
    id_doc_venta_propuesta bigint not null
        references doc_venta_propuesta,
    revision integer not null,
    fecha_emision timestamp not null default now(),
    id_rh_empleado_emision bigint not null
        references rh_empleado,
    snapshot jsonb not null,
    hash_documento varchar(128),
    enviado boolean not null default false,
    fecha_envio timestamp,
    medio_envio varchar(30),
    destinatarios jsonb,
    constraint uq_doc_venta_propuesta_version_revision
        unique (id_doc_venta_propuesta, revision),
    constraint ck_doc_venta_propuesta_version_medio
        check (medio_envio is null or medio_envio in ('CORREO', 'WHATSAPP', 'DESCARGA', 'PORTAL'))
);

create index ix_doc_venta_propuesta_version_propuesta
    on doc_venta_propuesta_version (id_doc_venta_propuesta, revision desc);
```

El `snapshot` debe incluir encabezado comercial, partidas, impuestos, contenido de secciones, fichas técnicas, condiciones de pago y metadatos de plantilla tal como existían al emitir. Esto permite reproducibilidad y auditoría aunque la cotización cambie después. El PDF debe ser el único archivo con `tipo = 'PDF_EMITIDO'` por versión; agregar una FK de `doc_venta_propuesta_archivo.id_doc_venta_propuesta_version` al finalizar la creación de ambas tablas.

```sql
alter table doc_venta_propuesta_archivo
    add constraint fk_doc_venta_propuesta_archivo_version
        foreign key (id_doc_venta_propuesta_version)
        references doc_venta_propuesta_version;
```

#### H. Plantillas (segunda entrega de la fase 1, si se requiere)

```sql
create table doc_venta_propuesta_plantilla
(
    id bigserial primary key,
    descripcion varchar(300) not null,
    codigo varchar(80) not null unique,
    activo boolean not null default true,
    contenido_configuracion jsonb,
    fecha_registro timestamp not null default now(),
    id_rh_empleado_registro bigint
        references rh_empleado
);

create table doc_venta_propuesta_plantilla_seccion
(
    id bigserial primary key,
    id_doc_venta_propuesta_plantilla bigint not null
        references doc_venta_propuesta_plantilla on delete cascade,
    codigo varchar(60) not null,
    titulo varchar(300) not null,
    orden integer not null,
    visible boolean not null default true,
    obligatorio boolean not null default false,
    contenido_base jsonb,
    constraint uq_doc_venta_propuesta_plantilla_seccion
        unique (id_doc_venta_propuesta_plantilla, codigo)
);
```

### 6.3 Consideración sobre eliminaciones

Antes de aplicar `on delete cascade`, confirmar el estándar del proyecto. Si las tablas de venta no se eliminan físicamente o si se requiere auditoría estricta, conservar registros con baja lógica en lugar de cascada.

---

## 7. Editor de contenido

### Decisión recomendada

Usar un componente reutilizable de editor de texto enriquecido ya existente o el componente estándar que Arcarius adopte para contenido con formato. No crear un editor ad hoc para esta funcionalidad.

El editor debe soportar, como mínimo:

- Títulos y subtítulos.
- Negritas, cursivas, subrayado y listas.
- Párrafos y alineación.
- Tablas simples.
- Enlaces.
- Inserción de imágenes desde archivos de propuesta.
- Salto de página lógico.
- Texto de solo lectura en secciones bloqueadas.

### Representación de contenido

- Guardar el contenido principal como JSON de bloques del editor elegido.
- Sanitizar siempre cualquier HTML generado antes de renderizarlo.
- No permitir scripts, iframes arbitrarios, estilos inline no controlados ni URLs inseguras.
- Las secciones con datos críticos (tabla económica, folio, cliente, totales, impuestos, revisión y firma) serán bloques del sistema, no texto libre editable.

---

## 8. Generación de PDF

### Recomendación

Generar el PDF desde API Java/JasperReports, no desde el navegador como fuente oficial. El navegador puede usarse para vista previa, pero el PDF oficial debe salir del backend para asegurar uniformidad, folios, saltos de página, tablas largas, encabezados y trazabilidad.

El reporte Jasper deberá recibir como parámetro principal `id_doc_venta_encabezado`, siguiendo el patrón ya utilizado por los reportes de compras, ventas, inventarios y gastos de Arcarius. A partir de ese ID, los queries del reporte deben obtener el encabezado, las partidas, la propuesta, secciones, fichas técnicas, condiciones de pago, imágenes y datos de revisión.

### Datos de salida

- Encabezado y datos de empresa.
- Datos del cliente, contacto y proyecto.
- Folio de cotización y revisión.
- Secciones visibles y ordenadas.
- Tabla de partidas de `doc_venta_detalle`.
- Fichas técnicas por partida.
- Imágenes/anexos seleccionados.
- Condiciones de pago.
- Totales e impuestos actuales.
- Firma/responsable.
- Pie de página con confidencialidad, número de página y fecha de emisión.

### Reglas

- No emitir si faltan campos obligatorios de la plantilla.
- Si el cliente configuró que determinado estatus es requisito de emisión, validar el estatus actual mediante el flujo existente; no crear validaciones de autorización propias de esta funcionalidad.
- Generar `snapshot` antes de crear el PDF.
- Guardar PDF, imágenes y anexos como `bytea` en PostgreSQL, con nombre, MIME type, tamaño y hash.
- Asociar el PDF a la versión y nunca sobrescribir el binario de una versión emitida.

---

## 9. API REST sugerida

Respetar la estructura, seguridad JWT, control de permisos, mensajes y convenciones actuales de la API de Arcarius. Los nombres definitivos deberán ajustarse al patrón real de endpoints del proyecto.

| Método | Endpoint sugerido | Función |
|---|---|---|
| GET | `/ventas/documento/{id}/propuesta` | Obtener propuesta activa y configuración. |
| POST | `/ventas/documento/{id}/propuesta` | Crear propuesta desde plantilla. |
| PUT | `/ventas/documento/{id}/propuesta` | Guardar datos generales y secciones. |
| GET | `/ventas/documento/{id}/propuesta/partidas` | Obtener partidas y configuración técnica. |
| PUT | `/ventas/documento/{id}/propuesta/partidas/{idDetalle}` | Guardar configuración técnica de una partida. |
| POST | `/ventas/documento/{id}/propuesta/archivos` | Cargar/relacionar imagen o anexo. |
| DELETE | `/ventas/documento/{id}/propuesta/archivos/{idArchivo}` | Retirar relación de archivo según permisos. |
| POST | `/ventas/documento/{id}/propuesta/validar` | Validar contenido, consistencia con partidas y requisitos de plantilla antes de emitir. |
| POST | `/ventas/documento/{id}/propuesta/emitir` | Crear revisión, snapshot y PDF. |
| GET | `/ventas/documento/{id}/propuesta/versiones` | Consultar historial de revisiones. |
| GET | `/ventas/documento/{id}/propuesta/versiones/{revision}/pdf` | Descargar PDF inmutable. |
| POST | `/ventas/documento/{id}/propuesta/versiones/{revision}/enviar-correo` | Enviar PDF y registrar actividad. |

### Seguridad API

- Validar que el usuario tenga acceso a la empresa/base de datos del documento.
- Validar permisos actuales de documento y permisos nuevos de edición de propuesta, sin sustituir los permisos existentes de cambio de estatus.
- No aceptar IDs de partidas que no pertenezcan al encabezado indicado.
- Verificar tipo MIME, extensión, peso y acceso de archivos.
- Recuperar archivos `bytea` mediante endpoints autorizados, devolviendo MIME type y nombre correctos; no exponer binarios sin validar acceso al documento.
- Registrar emisión, envío y cambios relevantes en auditoría/historial. Las autorizaciones, cuando existan, pertenecen al historial y flujo de estatus actual del documento.

---

## 10. Requisitos Angular y de UX

### Obligatorio: preservar estilos de Arcarius

Antes de implementar, revisar y reutilizar los estilos, componentes, variables SCSS, patrones de formulario, tablas, botones, modales, offcanvas, badges, loaders, validaciones y notificaciones **ya documentados y utilizados en el proyecto Web de Arcarius**.

No crear una estética nueva para esta funcionalidad. En particular:

- No introducir frameworks CSS nuevos.
- No reemplazar Bootstrap/ng-bootstrap, FontAwesome, ngx-datatable, SCSS ni los componentes actuales de Arcarius.
- No modificar estilos globales ni componentes compartidos sin confirmar su impacto.
- Reutilizar los estilos de pestañas, formularios, botones primarios/secundarios, cards, tablas, alertas y validaciones existentes.
- Mantener responsive, i18n y accesibilidad conforme a las prácticas actuales del proyecto.
- Si hace falta un estilo nuevo, crearlo localmente en el componente y siguiendo los tokens/convenciones SCSS existentes.

### Comportamiento UI

- Cargar la propuesta en forma diferida al abrir la pestaña para no afectar el desempeño normal del Documento.
- Guardar borrador explícitamente y advertir sobre cambios sin guardar.
- Mostrar claramente si los cambios a Partidas requieren nueva revisión.
- Mantener la edición económica donde hoy se realiza; desde Propuesta técnica solo mostrar la tabla derivada y un acceso contextual a la partida original.
- Usar tablas editables solo para fichas técnicas y condiciones de pago, siguiendo los controles visuales existentes.
- Proporcionar vista previa antes de emitir.
- En versiones emitidas, mostrar contenido en modo lectura y descargar PDF desde el historial.

---

## 11. Permisos sugeridos

Definir permisos usando la infraestructura actual de seguridad de Arcarius.

| Permiso | Acción |
|---|---|
| `VENTA_PROPUESTA_CONSULTA` | Consultar propuesta y PDFs. |
| `VENTA_PROPUESTA_EDITA` | Crear y modificar borradores. |
| `VENTA_PROPUESTA_EMITE` | Generar PDF oficial y enviar, sujeto al estatus configurado actualmente para la cotización. |
| `VENTA_PROPUESTA_PLANTILLA_ADMIN` | Administrar plantillas y bloques estándar. |

Los permisos pueden mapearse a los perfiles y controles de `rh_empleado`/seguridad ya existentes, sin introducir un mecanismo paralelo. Los permisos para cambiar de `Solicitado` a `Autorizado`, autorizar por monto u operar cualquier otro estado siguen siendo exclusivamente los que hoy administra Documento.

---

## 12. Validaciones de negocio

1. Solo puede existir una propuesta activa por `id_doc_venta_encabezado`.
2. La propuesta solo aplica a documentos configurados como cotización.
3. La propuesta debe tener al menos una partida incluida para emitir.
4. La vigencia de la propuesta debe coincidir o ser consistente con la vigencia comercial de la cotización.
5. Las condiciones de pago por porcentaje deben sumar 100.0000.
6. Los importes visualizados en la propuesta se calculan desde el documento actual; no se capturan manualmente en la propuesta.
7. No se puede emitir una versión si faltan secciones obligatorias de la plantilla.
8. No se puede modificar una versión emitida; se crea una revisión posterior.
9. Si cambia una partida después de emisión, indicar visualmente `Revisión requerida`.
10. Los archivos visibles en PDF deben ser imágenes o anexos permitidos, almacenados en `bytea` y pertenecientes a la misma propuesta.
11. El documento PDF de una versión debe conservar hash y datos de emisión para auditoría.
12. Cancelar o eliminar la cotización debe respetar el comportamiento estándar de Documento y preservar la trazabilidad requerida.
13. El tamaño máximo de archivos `bytea` y los formatos permitidos deben definirse en configuración o constantes de aplicación, sin codificar límites inconsistentes entre Angular y API.

---

## 13. Integraciones futuras

No implementar inicialmente, pero diseñar sin bloquear estas extensiones:

1. **CRM:** iniciar propuesta desde oportunidad y registrar envío/lectura.
2. **Proyectos:** al aceptar, convertir información relevante a `crm_proyecto`, tareas, presupuesto y calendario.
3. **Cobranza:** generar programa de anticipos/hitos desde condiciones de pago autorizadas.
4. **Compras/producción:** consultar alcances, fichas y anexos entregados al cliente.
5. **Portal de clientes:** liga pública segura para consulta, descarga y aceptación.
6. **Firma electrónica:** aceptación mediante firma o proveedor externo.
7. **IA asistida:** sugerir alcance, exclusiones o borradores solo desde bloques aprobados por la empresa; nunca emitir automáticamente.

---

## 14. Plan de implementación

### Etapa 0 — Descubrimiento técnico

- Localizar el componente `Documento`, servicios Angular, endpoints y procedimientos actuales de cotización.
- Confirmar nombres reales y estructura de `doc_venta_encabezado`, `doc_venta_detalle`, archivos, estatus, seguridad y auditoría.
- Revisar estilos y documentación existentes de la app antes de crear UI.
- Confirmar cómo se recibe `id_doc_venta_encabezado` en los reportes Jasper actuales y reutilizar ese patrón.
- Confirmar la tabla o convención actual para almacenar archivos `bytea`; reutilizarla si es compatible para no crear un mecanismo de archivo paralelo.

### Etapa 1 — Base de datos y API base

- Crear tablas mínimas: propuesta, secciones, detalle técnico, especificaciones, condiciones de pago, versión y archivos.
- Crear endpoints de consulta, creación, guardado y validación.
- Integrar permisos de propuesta sin alterar permisos ni transiciones de estatus existentes; incorporar auditoría.
- Pruebas de integridad entre propuesta, encabezado y partidas.

### Etapa 2 — Interfaz dentro de Documento

- Crear la segunda pestaña Propuesta técnica sin modificar el contenido, comportamiento ni capacitación necesaria de la pestaña Documento existente.
- Crear desde plantilla.
- Editar secciones y fichas técnicas.
- Configurar condiciones de pago y adjuntar imágenes.
- Implementar vista previa.

### Etapa 3 — Emisión y trazabilidad

- Generar snapshot/PDF con JasperReports.
- Guardar PDF y anexos en campos `bytea` de PostgreSQL.
- Mostrar historial y descargar PDFs emitidos.
- Enviar por correo y registrar actividad.

### Etapa 4 — Prueba piloto

- Probar con una cotización de proyecto real y una plantilla técnico-comercial.
- Validar con Ventas, Operación/Proyectos y administración.
- Corregir campos, secciones y diseño antes de habilitar para más clientes.

---

## 15. Criterios de aceptación de la primera versión

- Desde una cotización existente, el usuario puede crear una propuesta técnica sin volver a capturar cliente, moneda, partidas ni importes.
- Puede seleccionar una plantilla y editar sus secciones permitidas.
- Puede asociar fichas técnicas e imágenes a partidas individuales.
- Los cambios económicos realizados en Partidas se reflejan en el preview mientras esté en borrador.
- Puede registrar condiciones de pago y validar que el total sea correcto.
- Puede emitir un PDF con folio, revisión y fecha.
- Cada PDF emitido queda disponible en historial y no cambia aunque la cotización se modifique posteriormente.
- La funcionalidad respeta permisos y estilos actuales de Arcarius.
- Los flujos existentes de cotización, remisión, factura y timbrado continúan funcionando sin regresiones.

---

## 16. Decisiones que deben validarse antes de iniciar

1. ¿Qué `id_doc_tipo` actuales se consideran cotizaciones y deberán habilitar la pestaña?
2. Confirmar el nombre exacto de la columna de estatus del encabezado y las tablas que actualmente gestionan permisos y transiciones; no crear estados de propuesta.
3. ¿Qué componente estándar de editor enriquecido está vigente en Arcarius Web?
4. ¿El PDF se construirá con una plantilla Jasper única y secciones dinámicas, o existen reportes de cotización reutilizables?
5. ¿Cuál es la tabla/convención estándar de archivos `bytea` que debe reutilizarse o tomarse como referencia?
6. ¿Qué estatus existentes, configurados por cliente, permitirán emitir o enviar una propuesta cuando se requiera control adicional?
7. ¿La primera plantilla será genérica de proyecto o se configurará específicamente para el cliente piloto?

---

## 17. Instrucción de cierre para Codex

Antes de modificar código o base de datos, inspeccionar la implementación actual del componente Documento y las convenciones existentes. Implementar por etapas y entregar primero una propuesta de archivos a modificar, modelo real encontrado y ajustes requeridos a esta especificación.

Preservar completamente la operación actual de cotizaciones, remisiones, facturación y timbrado. La primera pestaña de Documento debe permanecer funcionalmente intacta; la nueva funcionalidad se concentrará en la segunda pestaña Propuesta técnica. Cualquier cambio a componentes compartidos, estilos globales, tablas centrales de venta, flujos de estatus o reportes existentes deberá justificarse y validarse antes de aplicarse. No crear ni modificar catálogo, transiciones o permisos de estatus: usar siempre la configuración existente por cliente.
