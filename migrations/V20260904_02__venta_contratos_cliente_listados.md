# Contratos dentro de la ficha del cliente

## Alcance
Pestañas de información y contratos, listado filtrado por el cliente seleccionado
 y registro mediante panel lateral. No modifica el servicio de conversiones.

## Despliegue
1. Aplicar V20260904_02__venta_contratos_cliente_listados.sql en las bases correspondientes.
2. Desplegar CtrClienteContratos y MdlClienteContrato en ArcariusServices10.1.
3. Desplegar los cambios Angular del módulo de ventas.

No se ha aplicado la migración ni se ha escrito información en bases de datos.
El script agrega dos funciones en venta: get_cliente_contratos(bigint) y
get_cliente_contrato_plantillas(). No modifica tablas ni datos existentes.
No depende de get_contrato_variables para listar o registrar: esa función se
utilizará posteriormente en la generación de documentos.
Antes de CREATE OR REPLACE, respaldar cualquier definición previamente desplegada.
El rollback adjunto solo corresponde a una primera instalación.

## API
- GET /api/venta/contratos/cliente/{idCliente}: listado de contratos del cliente.
- GET /api/venta/contratos/plantillas: catálogo existente de plantillas.
- POST /api/venta/contratos/cliente/{idCliente}: registrar un contrato.

El POST recibe id_cliente_contrato, fecha, fecha_inicia y fecha_termina (opcional).
El cliente proviene exclusivamente de la ruta. Devuelve numero=1 y respuesta.id
como cadena para conservar bigint. Los IDs de plantillas y contratos del listado
se entregan igualmente como cadenas. El ID de cliente sigue el tipo numérico del
componente Angular existente.

Se mantienen MdlMensaje y ResponseEntity<JSONObject>. La conexión se obtiene del
token con DatabaseService. Consultas e INSERT usan PreparedStatement y todos los
recursos SQL se cierran con try-with-resources. No hay cambios JWT/SecurityConfig/CORS.

No se usa IngresaDatos porque su implementación actual lee id como int y no
contempla campos long en el enlace de parámetros. El INSERT parametrizado conserva
los bigint de las tablas y copia el texto legacy de la plantilla para escritorio.
El archivo del contrato se conserva sin modificaciones: no se interpreta como PDF
firmado porque también puede contener XML FIEL histórico.

## Índices
Las uniones aprovechan las PK existentes. Verificar si ya hay un índice con
cliente_contrato_cliente.id_cliente como primera columna. Si el volumen lo requiere,
se recomienda agregar uno sobre (id_cliente, fecha_inicia DESC, id DESC) en una
migración posterior, evitando duplicar índices existentes.

## Validación funcional en el entorno del desarrollador
- Abrir un cliente con contratos y verificar que no aparecen los de otro cliente.
- Cambiar entre pestañas: conservar información no guardada en la ficha.
- Cliente nuevo: indicar que primero debe guardarse; impedir el alta de contratos.
- Nuevo contrato: probar plantilla, firma e inicio obligatorios y término opcional.
- Rechazar término anterior al inicio también llamando directamente a la API.
- Guardar: cerrar solo el panel de alta, actualizar listado y mostrar mensaje estándar.
- Cancelar: conservar la ficha del cliente abierta, sin insertar registros.
- Probar repetidamente abrir/cerrar el alta y cerrar después la ficha del cliente.
- Comprobar 25% en escritorio, 50% en tablet (768–991px) y 100% en móvil (<768px).
- Verificar teclado, foco y scroll del panel; pie de acciones visible.
- Sin plantillas, sin contratos, filtro sin resultados y error de red con reintento.
- Probar clientes en bases distintas mediante sus tokens respectivos.
- Validar compatibilidad desde escritorio con el contrato recién registrado.

Validación local: TypeScript, compilación aislada de las clases Java nuevas,
sintaxis de las plantillas Angular y compilación de los SCSS modificados.
No se iniciaron servidores. La prueba visual y de persistencia queda para
NetBeans/TomEE y PostgreSQL en el entorno local del desarrollador.
