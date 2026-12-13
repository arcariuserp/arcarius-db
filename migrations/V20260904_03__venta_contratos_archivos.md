# Word, PDF y evidencia de contratos de clientes

## Comportamiento
En la pestaña Contratos, el menú Archivos ofrece descargar Word completado,
descargar PDF generado, importar PDF firmado y descargar la última evidencia.
La importación permite selección y drag & drop dentro de un offcanvas del mismo
ancho que el alta (25% escritorio, 50% tablet, 100% móvil).

La primera descarga genera Word y PDF juntos usando la plantilla de
cliente_contrato.archivo y venta.get_contrato_variables(cliente_contrato_cliente.id).
Conserva ambos formatos, la plantilla y variables de esa emisión. No regenera
al descargar nuevamente: modificar catálogos o plantillas no altera lo emitido.
No se incluye una acción de regeneración en esta entrega.

Las evidencias se agregan al historial. La última queda disponible para descarga.
No se modifica el contenido binario del PDF ni se valida criptográficamente una firma.
El historial se conserva en DB; su navegación visual queda fuera de esta entrega.
La importación también permite incorporar contratos firmados históricos antes de
una generación web, por lo que no presume equivalencia entre el PDF importado y
los documentos generados.

## Despliegue
1. Aplicar V20260904_03__venta_contratos_archivos.sql después de 01 (variables) y 02 (listados).
2. Desplegar los cambios en utilerias: ConvertController.java y utilerias/DocPipeline.java.
3. Configurar la comunicación interna y desplegar las clases Java de ArcariusServices10.1.
4. Desplegar Angular y comprobar descarga/importación en el entorno del desarrollador.

No se han aplicado migraciones ni desplegado servicios desde Codex.

### Configuración de ArcariusServices10.1
Usar el mecanismo AppConfig existente (application.properties, propiedad JVM o variable de entorno):

- contratos.utilerias.url / CONTRATOS_UTILERIAS_URL: URL completa de la nueva operación,
  por ejemplo https://<servidor-interno>/utilerias/convert/docx-to-documents.
- contratos.utilerias.clave / CONTRATOS_UTILERIAS_CLAVE: clave interna compartida
  con utilerias. No se configura ni se transmite desde Angular.

### Configuración de utilerias
Definir la misma clave mediante la propiedad JVM contratos.utilerias.clave o la
variable de entorno CONTRATOS_UTILERIAS_CLAVE. La nueva operación verifica
X-Arcarius-Conversion-Key; sin configuración devuelve 503 y con clave incorrecta 401.
La operación existente /convert/docx-to-pdf conserva su contrato para Desktop.
LibreOffice y sus fuentes siguen instalados en Linux como en el flujo actual.

### Tamaños y tiempos
- Plantilla de entrada: hasta 10 MiB (límite actual del multipart en utilerias).
- Word y PDF generados: hasta 20 MiB cada uno.
- Evidencia PDF: un archivo no vacío de hasta 20 MiB, validado en Angular y Java.
- Conexión al conversor: 15 segundos; lectura: 120 segundos.
- Verificar que proxy y multipart del API permitan 20 MiB más el encabezado del
  formulario, y que el timeout del proxy permita completar la conversión.
- Las respuestas de descarga usan JSON/base64 para mantener MdlMensaje y
  ResponseEntity<JSONObject>; el transporte ocupa aproximadamente 4/3 del binario.

## Base de datos
Se agregan venta.cliente_contrato_emision (una emisión por contrato) y
venta.cliente_contrato_evidencia (historial de importaciones), con referencias a
public.cliente_contrato_cliente. La PK evita emisiones distintas ante concurrencia;
las importaciones se serializan bloqueando únicamente la fila de su contrato.
El índice de evidencia soporta obtener la última importación por contrato.

No se mantiene una conexión DB abierta durante la conversión HTTP. Antes de
almacenar se comprueba que no cambiaron plantilla ni variables. Ambas salidas
se insertan juntas o ninguna. Si otra solicitud ya emitió, se recupera esa emisión.

Se conserva cualquier PDF previo de cliente_contrato_cliente.archivo antes de
actualizarlo para compatibilidad con Desktop. Si contiene XML FIEL u otro binario,
se conserva intacto y la evidencia web se almacena en su tabla propia.
Las migraciones no modifican registros existentes. El rollback se detiene si
existen emisiones o evidencias; requiere decidir cómo conservarlas antes de revertir.

## Endpoints nuevos
Bajo /api/venta/contratos/cliente/{idCliente}/{idContrato}:
- POST /documento/word: generar/descargar Word.
- POST /documento/pdf: generar/descargar PDF.
- POST /firmado: multipart con campo archivo.
- GET /firmado: descargar última evidencia PDF.

Las descargas devuelven respuesta.nombre, respuesta.tipo y respuesta.contenido (base64).
Se mantienen numero, titulo, mensaje y respuesta de MdlMensaje. El frontend utiliza
los mensajes de la API y libera el bloqueo mediante finalize.
La conexión se obtiene con DatabaseService y se comprueba la pertenencia al cliente
en cada operación. Se usan PreparedStatement y try-with-resources. No se modifican
JWT, SecurityConfig ni CORS; el conversor nuevo requiere la clave interna indicada.
IngresaDatos no se usa para binarios, transacciones e identificadores bigint.

## Validación
Compilación TypeScript y Angular completa; compilación aislada de clases Java de API
y de los dos archivos de utilerias; compilación SCSS. Verificaciones Java sin servidor:
PDF válido sin alterar bytes, rechazo de HTML, PDF corrupto, DOCX inválido y ZIP ajeno,
y rechazo al superar el límite de lectura.

Pendiente en el entorno del desarrollador:
- Generar con una plantilla real y comprobar que Word/PDF contienen las mismas variables.
- Cambiar un dato de catálogo y comprobar que una segunda descarga conserva lo emitido.
- Dos descargas simultáneas: una única emisión y documentos consistentes.
- Contrato ajeno al cliente: rechazo sin devolver documentos ni guardar evidencia.
- Selección y drag & drop; archivo vacío, múltiples archivos y tamaño excedido.
- Importar dos PDFs y comprobar conservación del primero y descarga del último.
- Contrato con PDF histórico y contrato con XML FIEL: verificar preservación.
- Fallo del conversor o de red: no guardar una emisión parcial; permitir reintento.
- Verificar claves inválidas en la nueva operación interna de utilerias.
- Confirmar que Desktop continúa usando /docx-to-pdf.

No se iniciaron TomEE, LibreOffice ni servidores de prueba desde Codex.
