# Busqueda de documentacion de Arcarius

## Revision y alcance

- `public.crm_incidencia`: `id`, `descripcion`, `problema`, `solucion`,
  `id_crm_incidencia_clasifica`.
- `public.crm_incidencia_clasifica`: `id`, `descripcion`.
- `ayuda.listado(bigint)` lista `id` y `descripcion` por clasificacion.
- `ayuda.incidencia(bigint)` obtiene HTML y cantidad de PDF por ID.
- El portal publica las clasificaciones **7 a 43**. El responsable confirmo que
  todas sus incidencias son publicas, sin condicion adicional de estatus.
  No se inventa una columna `publicado`, ni se considera el estatus de CRM como publicacion.
- `SecurityConfig` ya permite GET `/api/publico/ayuda/**`. `CtrAyuda` usa
  `DatabaseService.getConnectionXOOK()`. El buscador mantiene exactamente ese origen.

El buscador restringe resultados, conteos, ranking y fragmentos al mismo conjunto.
No se cambia `ayuda.listado`, `ayuda.incidencia`, sus contratos o el flujo de edicion.
Riesgo previo, fuera del endpoint nuevo: detalle/descarga aceptan IDs sin comprobar
que pertenezcan a esos modulos. Conviene endurecer esas rutas en un cambio separado.

## Diseno PostgreSQL

Migracion: `migrations/V20261028_01__ayuda_busqueda_fts.sql`.
Reversion: `migrations/V20261028_01__ayuda_busqueda_fts_rollback.sql`.
Compatibilidad: PostgreSQL 13 o superior, base UTF8.

No hay tablas nuevas, columnas nuevas ni copias del HTML.

- `ayuda.html_a_texto(text)` elimina comentarios, script/style/objetos, etiquetas
  y atributos (incluidos datos base64 de imagen). Mantiene limites entre bloques,
  palabras con formato inline y entidades numericas/entidades comunes del editor.
- La conversion esta orientada al HTML enriquecido de las incidencias, no es un
  parser HTML5 universal ni un sanitizador. Entidades nombradas desconocidas se
  conservan literalmente para no perder texto. Validar documentos representativos
  si se incorporan nuevos editores o HTML malformado.
- `ayuda.documento_vector(text,text,text)` devuelve `tsvector` con configuracion
  explicita `pg_catalog.spanish`: titulo A, problema B, solucion C.
- `ix_crm_incidencia_ayuda_fts` es un **indice GIN parcial de expresion** sobre ese
  vector, solo en clasificaciones 7..43. Es equivalente al vector indexado sin
  necesitar una columna persistida, tabla espejo, trigger o sincronizacion aparte.
- Las escrituras normales de CRM actualizan el indice automaticamente. Cambiar
  clasificacion retira/incorpora el documento inmediatamente, sin cache de visibilidad.
- `ayuda.documentos_publicos()` centraliza el join y alcance confirmados.
  Todas las funciones son `SECURITY INVOKER`: no se eluden permisos o RLS del rol API.
- `ayuda.buscar_documentacion(text,bigint,integer,integer)` usa `websearch_to_tsquery`
  y `ts_rank_cd` con pesos D/C/B/A = 0.05/0.15/0.6/1.0, normalizacion 32.
  Orden estable por relevancia, descripcion e ID. Titulo > problema > solucion
  para coincidencias equivalentes.
- El total se obtiene antes de paginar; los fragmentos se calculan solo para la pagina.
- `ts_headline` devuelve hasta dos fragmentos. La API no transmite HTML confiable:
  `fragmento` contiene segmentos `{texto, destacado}` que Angular interpola como texto.
  Nunca pasar estos resultados al pipe `safeHtml` o a `bypassSecurityTrustHtml`.

No se hace OCR de imagenes ni extraccion del contenido binario de PDF. Solo se busca
el texto de los campos indicados. FTS reconoce variantes morfologicas en espanol,
pero no es IA ni entiende sinonimos arbitrarios. Comillas, OR y exclusiones siguen
la sintaxis de `websearch_to_tsquery`; stopwords o consultas solo negativas devuelven cero.

## Contrato API desacoplado

GET `/api/publico/ayuda/buscar?q=factura&modulo=8&pagina=0&tamano=10`

- `q`: 2..200 caracteres, obligatorio.
- `modulo`: opcional; solo 7..43.
- `pagina`: base cero, 0..1000.
- `tamano`: 1..20; Angular solicita 10.
- Limite de ejecucion JDBC: 5 segundos.
- Se conserva `ResponseEntity<JSONObject>`, HTTP 200 y envoltura `MdlMensaje`:

```json
{
  "numero": 1,
  "titulo": "Ayuda",
  "mensaje": "Informacion Correcta",
  "respuesta": {
    "consulta": "factura",
    "pagina": 0,
    "tamanoPagina": 10,
    "total": 1,
    "resultados": [{
      "id": 100,
      "idModulo": 8,
      "modulo": "Compras",
      "titulo": "Registrar una factura",
      "relevancia": 0.5,
      "fragmento": [
        {"texto": "Registrar una ", "destacado": false},
        {"texto": "factura", "destacado": true}
      ]
    }]
  }
}
```

Ejemplo ficticio; los IDs no representan datos reales.
Errores usan `numero < 0`, `titulo` y `mensaje`. Los errores internos no revelan SQL.
`PreparedStatement`, `ResultSet` se cierran con try-with-resources; la conexion del
pool se devuelve mediante `_DBconexion.Activar(false)` en finally, solo si fue abierta.

El componente Angular depende de `BusquedaDocumentacionService` y este contrato;
no conoce SQL, vectores, diccionarios o una biblioteca de otro motor. El endpoint
es la frontera estable: cambiar su proveedor despues no requiere cambiar la UI.
No se agregan interfaces/capas Java vacias para un segundo motor inexistente.

## Portal Angular

- Componente independiente de las pantallas de catalogo/detalle, declarado en PagesModule.
- Reactive Forms por modelo (`formulario`), consulta validada, modulo opcional.
- Debounce 300 ms, Enter/boton para busqueda inmediata, cancelacion de la peticion
  anterior al editar, paginacion y estados vacio/carga/error.
- `ng-block-ui` bloquea solo la zona de resultados; el formulario permanece editable.
  `finalize` libera el bloqueo por exito, error o cancelacion.
- Titulo, modulo y segmentos se muestran por interpolacion Angular. No se ejecuta HTML.
- Textos nuevos en `src/assets/i18n/es.json` y `en.json`, importados sin nuevas librerias.
  `idioma="en"` permite reutilizar el componente en ingles; idioma predeterminado es.
- Se conservan las rutas de detalle existentes `/pages/ayuda/:id`.

El tema compartido del portal esta en `src/assets/css/portal-ayuda.scss`, importado
desde `src/styles.scss` y limitado al contenedor `.portal-documentation`.
Cada pantalla conserva su SCSS local para la distribucion especifica. El encabezado
usa `.help-topbar`, no `.topbar` (esta ultima es fija en el tema administrativo antiguo).
El shell raiz contiene solo el router en flujo normal, sin altura 87vh, overflow
interno, cabecera duplicada ni pie absoluto. El documento es el unico scroll de la
pagina; el visor PDF puede tener su propio desplazamiento cuando corresponda.

## Evaluacion de pg_trgm

Para unas 500 guias, GIN/FTS es suficiente como motor principal. `pg_trgm` es util
para sugerir titulos ante errores como `factrura`, no reemplaza stemming ni semantica.

No se instala automaticamente: requiere aprobacion del DBA, comprobar el esquema
de la extension, medir falsos positivos y definir umbral con consultas reales.
`queries/ayuda_pg_trgm_evaluacion.sql` permite medirlo si ya esta instalado en public.
No activa un fallback ni cambia los resultados actuales.

Si la evaluacion lo justifica, un indice opcional (fuera de esta migracion) seria:

```sql
-- Requiere pg_trgm instalado/revisado por el DBA.
create index ix_crm_incidencia_ayuda_titulo_trgm
on public.crm_incidencia using gin
    (lower(ayuda.html_a_texto(descripcion)) public.gin_trgm_ops)
where id_crm_incidencia_clasifica between 7 and 43;
```

Preferir sugerencias explicitas solo cuando FTS no encuentre resultados, con la
misma funcion de visibilidad. No mezclar arbitrariamente `similarity` con `ts_rank_cd`
ni aplicar trigramas al HTML/base64 completo. Para 500 titulos un scan inicial
puede ser mas barato que otro indice: decidir con EXPLAIN ANALYZE, no por volumen supuesto.

## Despliegue y validacion

1. Confirmar PostgreSQL >=13 y UTF8, copia de seguridad y rol/pool del portal.
2. Revisar/aplicar la migracion en la base usada por la ayuda (no se ejecuta desde Angular).
   El CREATE INDEX normal toma bloqueos: programar ventana si CRM tiene muchas escrituras.
3. Ejecutar `tests/sql/ayuda_busqueda_fts.sql` con ON_ERROR_STOP. No modifica incidencias:
   usa fixtures temporales y compara visibilidad con los listados existentes.
4. Ejecutar `ANALYZE public.crm_incidencia` segun el procedimiento del DBA.
   Probar EXPLAIN sobre la funcion en el entorno real; un scan para 500 filas no es un defecto.
5. Desplegar Java y despues Angular. Probar consultas con tildes, comillas,
   sin resultados, stopwords, errores, modulo, paginacion y salida de una clasificacion publica.
6. Verificar aislamiento con el rol real: resultados/conteos no deben incluir
   clasificaciones distintas de 7..43 ni registros excluidos por RLS.

El indice tiene limites propios de tsvector (tamano/posiciones); HTML con imagenes se
limpia antes de indexar, pero validar documentos con texto excepcionalmente largo.
Si cambia `html_a_texto`, `documento_vector` o el diccionario, reconstruir el indice:
actualizar solo la funcion no reindexa entradas antiguas. Si cambia el criterio de
publicacion, revisar juntos `documentos_publicos`, el predicado parcial y las pruebas.

La reversion elimina solo funciones/indice nuevos, sin CASCADE y sin tocar el HTML.
Primero retirar/deshabilitar el endpoint y UI nuevos. Ninguno de estos scripts se
ejecuta automaticamente contra una base de datos del desarrollador o de produccion.
