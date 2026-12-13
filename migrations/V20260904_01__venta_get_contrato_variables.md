# Variables para contratos de clientes

La funcion `venta.get_contrato_variables(p_id_cliente_contrato bigint)` sigue
el patron SQL STABLE / JSONB de RH. El argumento identifica
`public.cliente_contrato_cliente.id`, no la plantilla `cliente_contrato.id`.
Las claves JSON no incluyen `${}`; el Word utiliza, por ejemplo,
`${ClienteNombre}` y `${ContratoFechaInicial}`.

## Instalacion y compatibilidad

- Aplicar el SQL homonimo en cada base correspondiente. No se ha ejecutado
  desde Codex contra ninguna base de datos.
- Requiere las tablas documentadas cliente_contrato_cliente, cliente_contrato
  y cliente, y el catalogo public.periodo usado por la funcion RH compartida.
- Confirmar que periodo.id identifica de forma unica los meses 1 a 12 y que
  sus descripciones estan completas. No hay DDL de periodo en la referencia
  local; esta dependencia procede de la funcion RH proporcionada.
- No modifica tablas, datos, funciones RH ni el servicio de conversiones.
- No usa cliente_contrato_variable, SQL dinamico ni una empresa fija.
- Antes de reemplazar una funcion ya desplegada, conservar su definicion.
  El rollback adjunto solo revierte una primera instalacion.
- No se requieren nuevos indices: las busquedas y relaciones usan las PK id
  documentadas. Confirmar la clave de periodo en el entorno de destino.

## Variables

| Clave | Origen |
| --- | --- |
| ContratoDescripcion | cliente_contrato.descripcion |
| ContratoFecha | cliente_contrato_cliente.fecha, en letras |
| ContratoFechaInicial | cliente_contrato_cliente.fecha_inicia, en letras |
| ContratoFechaFinal | cliente_contrato_cliente.fecha_termina, en letras |
| ClienteCodigo | cliente.codigo |
| ClienteNombre | cliente.nombre, paterno y materno |
| ClienteRFC | cliente.rfc |
| ClienteDomicilio | cliente.calle, num_ext, num_int y colonia |
| ClienteCorreo | cliente.correo |
| ClienteTelefono | cliente.tel_movil |

Los textos opcionales nulos se devuelven como cadena vacia. Nombre y domicilio
omiten partes nulas o vacias para evitar perder las partes disponibles.
La fecha final nula se conserva como JSON null: la plantilla y la validacion
de emision deben distinguir un contrato sin termino de un dato faltante.
Una fecha con mes ausente o sin descripcion en periodo produce JSON null;
debe bloquearse la emision si falta una fecha requerida.
Un contrato inexistente devuelve SQL NULL; la API debe tratarlo como no encontrado.

No se agregan municipio, estado, CP ni empresa: cliente no documenta esos
campos y el contrato no selecciona domicilio ni empresa. No inferir la empresa
del creador de la plantilla o elegir el primer domicilio de cliente_domicilio.

## Integracion pendiente

Java debe consultar `select venta.get_contrato_variables(?) as vars` usando
PreparedStatement.setLong y cerrar ResultSet, PreparedStatement y conexion.
La conexion debe resolverse mediante DatabaseService. La API administrativa
mantendra ResponseEntity<JSONObject> y MdlMensaje. Enviar este JSON como `vars`
al servicio de utilerias existente, junto con el DOCX de la plantilla.
Angular recibe datos y documentos mediante la API; no envia SQL ni resuelve
las variables. No requiere cambios JWT/CORS para instalar esta funcion.

## Validacion funcional recomendada

En una base de pruebas, usar IDs reales autorizados del entorno:

1. Contrato existente: comprobar que jsonb_typeof(resultado) = 'object',
   que hay 10 claves y que el cliente corresponde al contrato asignado.
2. Comparar las tres fechas contra el registro y el catalogo periodo.
3. Contrato sin fecha final: verificar ContratoFechaFinal = JSON null.
4. Cliente con apellidos o partes de domicilio nulas: conservar las partes
   presentes sin generar el texto literal "null".
5. ID inexistente y argumento NULL: verificar resultado SQL NULL.
6. Cliente con varios domicilios: verificar que no se multiplican resultados
   ni se selecciona una sucursal implicitamente.
7. Rellenar un Word de prueba con las 10 variables y revisar el PDF generado
   por utilerias en el entorno del desarrollador.

La revision local es estatica; no sustituye la creacion de la funcion y las
pruebas de resultados en PostgreSQL 13 o superior.
