/*
funcion para obtener el kardex de un producto en un rango de fechas, sin sus atributos y divisiones.
podemos dsecir que un kardex general, ya que no tiene columnas dinamicas, por lo que podemos devolver un record estatico.
Esta información es utilizada para completar la información de los kardex con atributos y divisiones de la 
funcion inventario.get_crsr_kardex_v11, que si devuelve un record dinamico.
*/

create or replace function inventario.get_kardex_v11(_id_rh_empleado bigint, _id_inv_producto bigint, _fecha1 date, _fecha2 date, _id_inv_almacen bigint, _id_inv_ubicacion bigint, _referencia character varying) returns TABLE(id bigint, "Almacen" character varying, "Ubicacion" character varying, "Entrada" numeric, "Salida" numeric, "Pedido" numeric, "BackOrder" numeric, "Existencia" numeric, "Apartado" numeric, "Disponible" numeric, "Costo ML" numeric, "Costo ME" numeric, "Valuacion ML" numeric, "Valuacion ME" numeric, "Fecha" timestamp without time zone, "Folio" character varying, "Estatus" character varying, "Proyecto" character varying, "Seies" character varying, "Lote" character varying, "Caducidad" character varying)
	language sql
as $$
    select
        inv_stock_auxiliar.id,
        inv_almacen.descripcion as almacen,
        inv_ubicacion.descripcion as ubicacion,
        trunc(inv_stock_auxiliar.entra, 4) as entrada,
        trunc(inv_stock_auxiliar.sale, 4) as salida,
        trunc(inv_stock_auxiliar.pedido, 4) as pedido,
        trunc(inv_stock_auxiliar.backorder, 4) as backorder,
        trunc(inv_stock_auxiliar.existencia, 4) as existencia,
        trunc(inv_stock_auxiliar.pedido_saldo, 4) as apartado,
        trunc(inv_stock_auxiliar.existencia - coalesce(inv_stock_auxiliar.pedido_saldo, 0), 4) as disponible,
        inv_stock_auxiliar.costo_ml,
        inv_stock_auxiliar.costo_me,
        inv_stock_auxiliar.valuacion_ml,
        inv_stock_auxiliar.valuacion_me,
        coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha) as fecha,
        coalesce(
            (doc_tipo.prefijo || lpad(doc_compra_encabezado.folio::varchar, 7, '0')),
            (dt_venta.prefijo || lpad(doc_venta_encabezado.folio::varchar, 7, '0'))
        ) as folio,
        (doc_estatus.descripcion || '|' || doc_estatus.color || '|' || public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')))::varchar as estatus,
        '[' || crm_proyecto.codigo || '] ' || crm_proyecto.descripcion as proyecto,
        inv_stock_auxiliar.ctrl_serie,
        inv_stock_auxiliar.ctrl_lote,
        inv_stock_auxiliar.ctrl_fecha_caducidad
    from public.inv_stock_auxiliar
        inner join public.inv_stock
            on inv_stock.id = inv_stock_auxiliar.id_inv_stock
            and inv_stock.id_inv_producto = _id_inv_producto
            and case when _id_inv_almacen   < 0 then true else inv_stock.id_inv_almacen = _id_inv_almacen end
            and case when _id_inv_ubicacion < 0 then true else inv_stock.id_inv_ubicacion = _id_inv_ubicacion end
        inner join public.fin_moneda on fin_moneda.id = inv_stock_auxiliar.id_fin_moneda
        inner join public.inv_producto on inv_producto.id = inv_stock.id_inv_producto
        inner join public.inv_almacen on inv_almacen.id = inv_stock.id_inv_almacen
        inner join public.inv_ubicacion on inv_ubicacion.id = inv_stock_auxiliar.id_inv_ubicacion
        left join public.doc_compra_detalle on doc_compra_detalle.id = inv_stock_auxiliar.id_doc_compra_detalle
        left join public.doc_compra_encabezado on doc_compra_encabezado.id = doc_compra_detalle.id_doc_compra_encabezado and doc_compra_encabezado.id_doc_estatus not in(-3)
        left join public.doc_tipo on doc_tipo.id = doc_compra_encabezado.id_doc_tipo
        left join public.doc_compra_estatus on doc_compra_estatus.id = inv_stock_auxiliar.id_doc_compra_estatus --and doc_compra_estatus.id_doc_estatus not in(3)

        left join public.doc_venta_detalle on doc_venta_detalle.id = inv_stock_auxiliar.id_doc_venta_detalle
        left join public.doc_venta_encabezado on doc_venta_encabezado.id = doc_venta_detalle.id_doc_venta_encabezado
        left join public.doc_tipo dt_venta on dt_venta.id = doc_venta_encabezado.id_doc_tipo
        left join public.doc_venta_estatus on doc_venta_estatus.id = inv_stock_auxiliar.id_doc_venta_estatus
        left join public.doc_estatus on doc_estatus.id = coalesce(doc_compra_estatus.id_doc_estatus, doc_venta_estatus.id_doc_estatus)
        left join public.crm_proyecto on crm_proyecto.id = inv_stock_auxiliar.id_crm_proyecto
    where
	    coalesce(doc_compra_estatus.fecha, doc_venta_estatus.fecha)::date between _fecha1 AND _fecha2
	    and
	        case when trim(_referencia) = '' then true
	        else coalesce(inv_stock_auxiliar.ctrl_serie, '') || coalesce(inv_stock_auxiliar.ctrl_lote, '') ilike '%' || _referencia || '%'
	        end
    order by
        fecha,
        inv_stock_auxiliar.id
$$;