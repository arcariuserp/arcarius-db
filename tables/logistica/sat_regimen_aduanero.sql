/*
    catalogo de regimen aduanero
+--+------+---------------------------------------------------------------------------------------------------------+--------------+----------+-----+
|id|codigo|descripcion                                                                                              |impo_expo     |inicial   |final|
+--+------+---------------------------------------------------------------------------------------------------------+--------------+----------+-----+
|1 |IMD   |Definitivo de importación.                                                                               |Entrada       |2024-07-17|null |
|2 |EXD   |Definitivo de exportación.                                                                               |Salida        |2024-07-17|null |
|3 |ITR   |Temporales de importación para retomar al extranjero en el mismo estado.                                 |Entrada       |2024-07-17|null |
|4 |ITE   |Temporales de importación para elaboración, transformación o reparación para empresas con programa IMMEX.|Entrada       |2024-07-17|null |
|5 |ETR   |Temporales de exportación para retornar al país en el mismo estado.                                      |Salida        |2024-07-17|null |
|6 |ETE   |Temporales de exportación para elaboración, transformación o reparación.                                 |Salida        |2024-07-17|null |
|7 |DFI   |Depósito Fiscal.                                                                                         |Salida,Entrada|2024-07-17|null |
|8 |RFE   |Elaboración, transformación o reparación en recinto fiscalizado.                                         |Salida,Entrada|2024-07-17|null |
|9 |RFS   |Recinto fiscalizado estratégico.                                                                         |Salida,Entrada|2024-07-17|null |
|10|TRA   |Tránsitos.                                                                                               |Salida,Entrada|2024-07-17|null |
+--+------+---------------------------------------------------------------------------------------------------------+--------------+----------+-----+

*/

create table sat_regimen_aduanero
(
	id bigserial
		primary key,
	codigo varchar,
	descripcion varchar,
	impo_expo varchar,
	inicial date,
	final date
);
