/*
    Catalogo de tipo de documentos aduanero
+--+------+----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+----------+-----+
|id|codigo|descripcion                                                                                                                                                                                         |inicial   |final|
+--+------+----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+----------+-----+
|1 |01    |Pedimento                                                                                                                                                                                           |2024-07-17|null |
|2 |02    |Autorización de importación temporal                                                                                                                                                                |2024-07-17|null |
|3 |03    |Autorización de importación temporal de embarcaciones                                                                                                                                               |2024-07-17|null |
|4 |04    |Autorización de importación temporal de mercancías, destinadas al mantenimiento y reparación de las mercancías importadas temporalmente                                                             |2024-07-17|null |
|5 |05    |Autorización para la importación de vehículos especialmente construidos o transformados, equipados con dispositivos o aparatos diversos para cumplir con contrato derivado de licitación pública    |2024-07-17|null |
|6 |06    |Aviso de exportación temporal                                                                                                                                                                       |2024-07-17|null |
|7 |07    |Aviso de traslado de mercancías de empresas con Programa IMMEX, RFE u Operador Económico Autorizado                                                                                                 |2024-07-17|null |
|8 |08    |Aviso para el traslado de autopartes ubicadas en la franja o región fronteriza a la industria terminal automotriz o manufacturera de vehículos de autotransporte en el resto del territorio nacional|2024-07-17|null |
|9 |09    |Constancia de importación temporal, retorno o transferencia de contenedores                                                                                                                         |2024-07-17|null |
|10|10    |Constancia de transferencia de mercancías                                                                                                                                                           |2024-07-17|null |
|11|11    |Autorización de donación de mercancías al Fisco Federal que se encuentren en el extranjero                                                                                                          |2024-07-17|null |
|12|12    |Cuaderno ATA                                                                                                                                                                                        |2024-07-17|null |
|13|13    |Listas de intercambio                                                                                                                                                                               |2024-07-17|null |
|14|14    |Permiso de Importación Temporal                                                                                                                                                                     |2024-07-17|null |
|15|15    |Permiso de importación temporal de casa rodante                                                                                                                                                     |2024-07-17|null |
|16|16    |Permiso de importación temporal de embarcaciones                                                                                                                                                    |2024-07-17|null |
|17|17    |Solicitud de donación de mercancías en casos de emergencias o desastres naturales                                                                                                                   |2024-07-17|null |
|18|18    |Aviso de consolidado                                                                                                                                                                                |2024-07-17|null |
|19|19    |Aviso de cruce de mercancias                                                                                                                                                                        |2024-07-17|null |
|20|20    |Otro                                                                                                                                                                                                |2024-07-17|null |
+--+------+----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+----------+-----+

*/

create table sat_documento_aduanero
(
	id bigserial
		primary key,
	codigo varchar,
	descripcion varchar,
	inicial date,
	final date
);
