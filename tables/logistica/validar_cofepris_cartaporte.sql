/*
    Validacion previa al timbrado de los atributos COFEPRIS.
    Reglas oficiales Carta Porte 3.1: CP159, CP160, CP161, CP162 y CP163.
*/

create or replace function logistica.validar_cofepris_cartaporte(
    p_id_log_planifica bigint
)
returns json
language sql
stable
as $$
    with validacion as (
        select detalle.id as id_log_planifica_detalle,
               detalle.descripcion,
               cofepris.sector_cofepris,
               array_remove(array[
                   case when cofepris.sector_cofepris in ('02', '05')
                             and nullif(trim(cofepris.nombre_ingrediente_activo), '') is null
                        then 'NombreIngredienteActivo' end,
                   case when cofepris.sector_cofepris in ('02', '04')
                             and nullif(trim(cofepris.nom_quimico), '') is null
                        then 'NomQuimico' end,
                   case when cofepris.sector_cofepris in ('01', '03')
                             and nullif(trim(cofepris.denominacion_generica_prod), '') is null
                        then 'DenominacionGenericaProd' end,
                   case when cofepris.sector_cofepris in ('01', '03')
                             and nullif(trim(cofepris.denominacion_distintiva_prod), '') is null
                        then 'DenominacionDistintivaProd' end,
                   case when cofepris.sector_cofepris in ('01', '02', '03')
                             and nullif(trim(cofepris.fabricante), '') is null
                        then 'Fabricante' end,
                   case when cofepris.sector_cofepris in ('01', '02', '03')
                             and cofepris.fecha_caducidad is null
                        then 'FechaCaducidad' end,
                   case when cofepris.sector_cofepris in ('01', '02', '03')
                             and nullif(trim(cofepris.lote_medicamento), '') is null
                        then 'LoteMedicamento' end,
                   case when cofepris.sector_cofepris in ('01', '02', '03')
                             and nullif(trim(cofepris.forma_farmaceutica), '') is null
                        then 'FormaFarmaceutica' end,
                   case when cofepris.sector_cofepris in ('01', '02', '03')
                             and nullif(trim(cofepris.condiciones_esp_transp), '') is null
                        then 'CondicionesEspTransp' end,
                   case when cofepris.sector_cofepris in ('01', '03')
                             and nullif(trim(cofepris.registro_sanitario_folio_autorizacion), '') is null
                        then 'RegistroSanitarioFolioAutorizacion' end,
                   case when cofepris.sector_cofepris = '04'
                             and nullif(trim(cofepris.num_cas), '') is null
                        then 'NumCAS' end,
                   case when cofepris.sector_cofepris = '05'
                             and nullif(trim(cofepris.num_reg_san_plag_cofepris), '') is null
                        then 'NumRegSanPlagCOFEPRIS' end,
                   case when cofepris.sector_cofepris = '05'
                             and nullif(trim(cofepris.datos_fabricante), '') is null
                        then 'DatosFabricante' end,
                   case when cofepris.sector_cofepris = '05'
                             and nullif(trim(cofepris.datos_formulador), '') is null
                        then 'DatosFormulador' end,
                   case when cofepris.sector_cofepris = '05'
                             and nullif(trim(cofepris.datos_maquilador), '') is null
                        then 'DatosMaquilador' end,
                   case when cofepris.sector_cofepris = '05'
                             and nullif(trim(cofepris.uso_autorizado), '') is null
                        then 'UsoAutorizado' end
               ], null) as campos_faltantes
          from public.log_planifica_detalle detalle
          join public.log_planifica_detalle_cofepris cofepris
            on cofepris.id_log_planifica_detalle = detalle.id
         where detalle.id_log_planifica = p_id_log_planifica
    ), errores as (
        select id_log_planifica_detalle,
               descripcion,
               sector_cofepris,
               campos_faltantes,
               'CP' || case sector_cofepris
                   when '01' then '159'
                   when '02' then '160'
                   when '03' then '161'
                   when '04' then '162'
                   when '05' then '163'
               end as codigo
          from validacion
         where cardinality(campos_faltantes) > 0
    )
    select json_build_object(
        'valido', not exists (select 1 from errores),
        'errores', coalesce((
            select json_agg(row_to_json(errores) order by id_log_planifica_detalle)
              from errores
        ), '[]'::json)
    );
$$;

comment on function logistica.validar_cofepris_cartaporte(bigint) is
    'Valida los campos requeridos por sector COFEPRIS conforme a las reglas CP159 a CP163 antes del timbrado.';

