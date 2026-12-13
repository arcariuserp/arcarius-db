/**
* Function: sistema.get_flujo_destinos
* Description: Genera un diagrama de trazabilidad documental para la version web.
* Reutiliza las funciones de escritorio sp_doc_relacion / sp_doc_relacion_fondo /
* sp_doc_relacion_diagrama sin modificarlas, y devuelve el modelo XML de mxGraph
* junto con metadatos para que el componente Angular lo renderice con maxGraph.
* Author: Jose Angeles
* Date: 2024-12-19
*/

create or replace function sistema.get_flujo_destinos(
    _id_rh_empleado bigint,
    _id bigint,
    _numerocompra bigint default null,
    _numerofinanza bigint default null,
    _numerogasto bigint default null,
    _numeromtto bigint default null
) returns jsonb
	language plpgsql
as $$
declare
    NumeroVenta bigint := _id;
    NumeroCompra bigint := coalesce(_numerocompra, -1);
    NumeroFinanza bigint := coalesce(_numerofinanza, -1);
    NumeroGasto bigint := coalesce(_numerogasto, -1);
    NumeroMtto bigint := coalesce(_numeromtto, -1);
    XmlDiagrama xml;
    Consultado varchar;
begin
    --==================================================================================================================
    -- Nombre: Jose Angeles
    -- Fecha: 2024-12-19
    -- observacion: Genera el modelo XML de trazabilidad reutilizando la logica del escritorio.
    -- Por compatibilidad actual, _id representa un documento de venta.
    --==================================================================================================================
    Consultado := 'V' || _id;

    XmlDiagrama := sistema.sp_doc_relacion(NumeroVenta, NumeroCompra, NumeroFinanza, NumeroGasto, NumeroMtto);

    --==================================================================================================================
	-- Creamos un objeto JSON con el XML y la informacion del documento consultado.
	--==================================================================================================================
    return jsonb_build_object(
        'xml', coalesce(XmlDiagrama::text, ''),
        'consultado', Consultado,
        'numeroVenta', NumeroVenta,
        'numeroCompra', NumeroCompra,
        'numeroFinanza', NumeroFinanza,
        'numeroGasto', NumeroGasto,
        'numeroMtto', NumeroMtto
    );
end;
$$;
