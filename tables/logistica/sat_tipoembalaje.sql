/*
    catalogo de tipos de embalaje
+--+---------------------------------------------------------------------------------------------------------------------------+------+
|id|descripcion                                                                                                                |codigo|
+--+---------------------------------------------------------------------------------------------------------------------------+------+
|1 |Bidones (Tambores) de Acero 1 de tapa no desmontable                                                                       |1A1   |
|2 |Bidones (Tambores) de Acero 1 de tapa desmontable                                                                          |1A2   |
|3 |Bidones (Tambores) de Aluminio de tapa no desmontable                                                                      |1B1   |
|4 |Bidones (Tambores) de Aluminio de tapa desmontable                                                                         |1B2   |
|5 |Bidones (Tambores) de Madera contrachapada                                                                                 |1D    |
|6 |Bidones (Tambores) de Cartón                                                                                               |1G    |
|7 |Bidones (Tambores) de Plástico de tapa no desmontable                                                                      |1H1   |
|8 |Bidones (Tambores) de Plástico de tapa desmontable                                                                         |1H2   |
|9 |Bidones (Tambores) de Metal que no sea acero ni aluminio de tapa no desmontable                                            |1N1   |
|10|Bidones (Tambores) de Metal que no sea acero ni aluminio de tapa desmontable                                               |1N2   |
|11|Jerricanes (Porrones) de Acero de tapa no desmontable                                                                      |3A1   |
|12|Jerricanes (Porrones) de Acero de tapa desmontable                                                                         |3A2   |
|13|Jerricanes (Porrones) de Aluminio de tapa no desmontable                                                                   |3B1   |
|14|Jerricanes (Porrones) de Aluminio de tapa desmontable                                                                      |3B2   |
|15|Jerricanes (Porrones) de Plástico de tapa no desmontable                                                                   |3H1   |
|16|Jerricanes (Porrones) de Plástico de tapa desmontable                                                                      |3H2   |
|17|Cajas de Acero                                                                                                             |4A    |
|18|Cajas de Aluminio                                                                                                          |4B    |
|19|Cajas de Madera natural ordinaria                                                                                          |4C1   |
|20|Cajas de Madera natural de paredes a prueba de polvos (estancas a los pulverulentos)                                       |4C2   |
|21|Cajas de Madera contrachapada                                                                                              |4D    |
|22|Cajas de Madera reconstituida                                                                                              |4F    |
|23|Cajas de Cartón                                                                                                            |4G    |
|24|Cajas de Plástico Expandido                                                                                                |4H1   |
|25|Cajas de Plástico Rígido                                                                                                   |4H2   |
|26|Sacos (Bolsas) de Tejido de plástico sin forro ni revestimientos interiores                                                |5H1   |
|27|Sacos (Bolsas) de Tejido de plástico a prueba de polvos (estancos a los pulverulentos)                                     |5H2   |
|28|Sacos (Bolsas) de Tejido de plástico resistente al agua                                                                    |5H3   |
|29|Sacos (Bolsas) de Película de plástico                                                                                     |5H4   |
|30|Sacos (Bolsas) de Tela sin forro ni revestimientos interiores                                                              |5L1   |
|31|Sacos (Bolsas) de Tela a prueba de polvos (estancos a los pulverulentos)                                                   |5L2   |
|32|Sacos (Bolsas) de Tela resistentes al agua                                                                                 |5L3   |
|33|Sacos (Bolsas) de Papel de varias hojas                                                                                    |5M1   |
|34|Sacos (Bolsas) de Papel de varias hojas, resistentes al agua                                                               |5M2   |
|35|Envases y embalajes compuestos de Recipiente de plástico, con bidón (tambor) de acero                                      |6HA1  |
|36|Envases y embalajes compuestos de Recipiente de plástico, con una jaula o caja de acero                                    |6HA2  |
|37|Envases y embalajes compuestos de Recipiente de plástico, con un bidón (tambor) exterior de aluminio                       |6HB1  |
|38|Envases y embalajes compuestos de Recipiente de plástico, con una jaula o caja de aluminio                                 |6HB2  |
|39|Envases y embalajes compuestos de Recipiente de plástico, con una caja de madera                                           |6HC   |
|40|Envases y embalajes compuestos de Recipiente de plástico, con un bidón (tambor) de madera contrachapada                    |6HD1  |
|41|Envases y embalajes compuestos de Recipiente de plástico, con una caja de madera contrachapada                             |6HD2  |
|42|Envases y embalajes compuestos de Recipiente de plástico, con un bidón (tambor) de cartón                                  |6HG1  |
|43|Envases y embalajes compuestos de Recipiente de plástico, con una caja de cartón                                           |6HG2  |
|44|Envases y embalajes compuestos de Recipiente de plástico, con un bidón (tambor) de plástico                                |6HH1  |
|45|Envases y embalajes compuestos de Recipiente de plástico, con caja de plástico rígido                                      |6HH2  |
|46|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con un bidón (tambor) de acero                |6PA1  |
|47|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con una jaula o una caja de acero             |6PA2  |
|48|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con un bidón (tambor) exterior de aluminio    |6PB1  |
|49|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con una jaula o una caja de aluminio          |6PB2  |
|50|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con una caja de madera                        |6PC   |
|51|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con bidón (tambor) de madera contrachapada    |6PD 1 |
|52|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con canasta de mimbre                         |6PD2  |
|53|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con un bidón (tambor) de cartón               |6PG1  |
|54|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con una caja de cartón                        |6PG2  |
|55|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con un envase y embalaje de plástico expandido|6PH1  |
|56|Envases y embalajes compuestos de Recipiente de vidrio, porcelana o de gres, con un envase y embalaje de plástico rígido   |6PH2  |
|57|Bultos de Plástico                                                                                                         |7H1   |
|58|Bultos de Tela                                                                                                             |7L1   |
|59|No aplica                                                                                                                  |Z01   |
+--+---------------------------------------------------------------------------------------------------------------------------+------+

*/

create table sat_tipoembalaje
(
	id bigserial
		primary key,
	descripcion varchar,
	codigo varchar
);