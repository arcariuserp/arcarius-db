# Catálogo de plantillas de contratos de ventas

## Alcance
CRUD de public.cliente_contrato desde Ventas > Contratos. Listado con búsqueda,
paginación, disponibilidad de Word, tamaño y cantidad de contratos de clientes
asignados. Alta y edición mediante offcanvas (25% escritorio, 50% tablet,
100% móvil), con carga por selección o drag & drop.

El alta requiere descripción y Word DOCX de hasta 10 MiB. En edición el archivo
es opcional: sin selección se conserva el actual. Quitar selección descarta
solamente el archivo local, no elimina el Word guardado. Se pueden editar las
descripciones de registros legacy que todavía no tienen Word.

La API valida extensión, tamaño y estructura ZIP de DOCX (existencia de
[Content_Types].xml y word/document.xml, con límite de descompresión). Angular
hace una comprobación preliminar de la cabecera ZIP; no sustituye al servidor.
No se aceptan .doc ni .docm. Las plantillas deben utilizar las variables
${variable} definidas en venta.get_contrato_variables.

El Word base se guarda en cliente_contrato.archivo, que ya utiliza la generación
de contratos. La descarga del catálogo devuelve ese archivo sin reemplazar
variables ni convertirlo. Las emisiones ya almacenadas conservan su plantilla
original; reemplazar Word afecta a contratos que todavía no han sido emitidos.

## Base de datos y despliegue
1. Aplicar V20260904_04__venta_catalogo_plantillas.sql después del esquema de ventas
   y las tablas ya utilizadas en el submódulo.
2. Desplegar CtrPlantillasContrato junto con los controladores y servicio de archivos
   del paso anterior, que aportan la validación DOCX y lectura limitada.
3. Desplegar Angular y verificar el CRUD en el entorno local del desarrollador.

La migración agrega venta.get_contrato_plantillas_catalogo(bigint default null).
No modifica la estructura de cliente_contrato ni altera datos existentes.
El rollback retira la función solo en una primera instalación; respaldar y
restaurar la definición previa si ya existía.

GET listado devuelve metadatos, no bytea. Usa PKs existentes; revisar si ya existe
un índice sobre cliente_contrato_cliente.id_cliente_contrato para el conteo de
asignaciones. No se crea otro sin confirmar los índices desplegados.

## API
Bajo /api/venta/contratos/plantillas:
- GET /catalogo: lista completa para el catálogo administrativo.
- GET /{id}: detalle sin binarios para edición.
- POST: multipart descripcion y archivo para alta.
- PUT /{id}: multipart descripcion y archivo opcional para edición.
- DELETE /{id}: eliminación protegida por las relaciones existentes.
- GET /{id}/word: Word base en respuesta.nombre, tipo y contenido base64.

Se conserva GET /plantillas existente para el selector de contratos de clientes.
Todos los endpoints utilizan ResponseEntity<JSONObject>, MdlMensaje,
DatabaseService por token y PreparedStatement. Connection, ResultSet,
PreparedStatement e InputStream se cierran mediante try-with-resources.
No se usa IngresaDatos: actualmente no maneja bigint/bytea requeridos aquí.
No hay cambios JWT, SecurityConfig, CORS ni en utilerias.

Al crear se registra id_rh_empleado_registro desde el usuario del token y se
utiliza el default de fecha_registro. Al editar se conservan esos datos y el
texto HTML legacy de contrato. La UI confirma la eliminación y la bloquea
cuando hay asignaciones de clientes; el servidor maneja también referencias
legacy de otras tablas mediante la protección de llaves foráneas.

No se requieren librerías nuevas, licencias ni componentes Syncfusion.
Se mantiene el breadcrumb y se retira de la ruta el resolver provisional que
solo devolvía true. No se ejecuta la generación PDF al administrar plantillas.

## Validación
Validación local de TypeScript, compilación de clases Java y SCSS.
No se iniciaron servidores ni se aplicó la migración en PostgreSQL.

Comprobar en el entorno del desarrollador:
- Alta con descripción y DOCX, tanto por selección como por drag & drop.
- Archivo vacío, formato incorrecto, varios archivos y Word mayor de 10 MiB.
- Editar descripción sin archivo: descargar y comparar que conserva el Word.
- Reemplazar Word: descargar el nuevo archivo y generar un contrato aún no emitido.
- Quitar selección: mantener el archivo previamente almacenado.
- Plantilla con contratos asignados: impedir eliminación en UI y API.
- Plantilla con referencias de membresías u otros usos: rechazar eliminación por FK.
- Eliminar una plantilla libre, con confirmación; cancelar no debe borrar nada.
- Búsqueda, paginación, errores de red y reintento.
- Usuarios con tokens de distintas bases: mantener separación de datos.
- En móvil: panel al 100%, scroll interno y acciones visibles.
