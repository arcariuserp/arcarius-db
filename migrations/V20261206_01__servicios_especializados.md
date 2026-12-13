# Servicios especializados en Nómina

1. Confirmar en la base objetivo el esquema existente `rrhh` (que aloja las tablas y funciones REPSE), `public.cliente_domicilio.centrotrabajo`, `public.conf_registro_patronal.id_conf_empresa` y la función `venta.get_contrato_variables(bigint)`. Corroborar que `nom_registro.entra/sale` son timestamptz antes de usar asistencia.
2. Aplicar la migración, publicar el controlador, y configurar la entrada de menú para la ruta Angular `/rhnomina/servicios-especializados` (o su ruta completa según el prefijo del menú). El API usa el usuario del token y no concede accesos en la migración. Registrar autorizaciones específicas en `rrhh.repse_acceso` para cada usuario/empresa, con `puede_editar=false` para consulta.
3. Seleccionar cotizaciones de tipo 1032 (autorizado 21 o convertido 4), usar centros marcados del beneficiario y comprobar cortes con servicios manuales y por intervalos.
4. Las plantillas HTML usan marcadores `${NombreVariable}`, compatibles con las variables de Venta devueltas por `venta.get_contrato_variables`. El expediente agrega ContratoNumero, ContratoTipo, ContratoObjeto, ContratoMonto, ContratoMoneda, EmpresaNombre, EmpresaRFC y EmpresaRepresentante. Los marcadores no reconocidos impiden guardar; no se usa Word. La regeneración guarda el HTML anterior y los valores contractuales anteriores en la bitácora.
5. La exportación preliminar es por servicio revisado. No calcula días ni es un layout oficial. El SBC aplica literalmente el último salario por fecha inicial, con `sdi_fijo+sdi_variable`, sin corte histórico ni consulta a `nom_imss_salario`.

La reversión se detiene si hay expedientes. No elimina contratos existentes ni cambia el esquema de domicilios o de registros patronales.
