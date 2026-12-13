/*
tabla de proyectos, los cuales se pueden utilizar en diferentes modulos del sistema como son compras, ventas, gastos.
El objetivo de los proyectos es poder llevar un control de consumos de materiales, mano de obra, gastos, servicios, cotizaciones y facturación. Con esta información se puede determinar una utilidad bruta por proyecto.
Adicionalmente se tiene un contenedor de archivos, se puede tener un seguimiento de tareas en formatos de lista, kanban o gantt.
*/


create or replace function proyectos.get_proyectos(_id_rh_empleado bigint, _descripcion character varying) returns json
	language plpgsql
as $$
DECLARE
	Resultado json;
BEGIN
	--==================================================================================================================
	-- Nombre: Jose Angeles
	-- Fecha: 2023-1020
	-- Observaciones: Obtencion de listado de proyectos
	--==================================================================================================================
		select
		    json_agg(row_to_json(datos))
		from (
			select
                crm_proyecto.id,
                row_number() over (order by (crm_proyecto.fecha_final - current_date) desc) posicion,
                doc_tipo.prefijo || lpad(crm_proyecto.folio::varchar, 7, '0') folio,
                conf_registro_patronal.registro,
                'proyecto/' || crm_proyecto.id as link,
                cliente.nombre cliente,
                rh_empleado.nombre || ' ' || rh_empleado.paterno || ' ' || rh_empleado.materno,
                crm_proyecto.descripcion,
                crm_proyecto.fecha_inicial,
                crm_proyecto.fecha_final,

                case when crm_proyecto.fecha_final - current_date > 0 then
                    '<i class="fa fa-arrow-up" style="color: green;"></i> '
                else
                    '<i class="fa fa-arrow-down" style="color: red;"></i> '
                end || crm_proyecto.fecha_final - current_date as eficiencia,

                crm_proyecto_tipo.descripcion as tipo,
                count(crm_proyecto_tarea.id) tarea_conteo,
                coalesce((
                    select
                        doc_estatus.descripcion
                    from public.doc_compra_encabezado
                        inner join doc_estatus on doc_estatus.id = doc_compra_encabezado.id_doc_estatus
                    where
                        id_doc_tipo = 1038
                        and id_doc_venta_encabezado in(
                            select id from public.doc_venta_encabezado where id_doc_tipo = 1032 and id_crm_proyecto = crm_proyecto.id
                        )
                    limit 1
                ), '') costo_estatus,
                doc_estatus.descripcion estatus,
				doc_estatus.color estatus_color,
				public._fn_color_contraste(coalesce(doc_estatus.color, '#9e9e9e')) as estatus_texto_color
            from public.crm_proyecto
                inner join public.doc_tipo on doc_tipo.id = 1048
                inner join public.crm_proyecto_tipo on crm_proyecto_tipo.id = crm_proyecto.id_crm_proyecto_tipo
                inner join public.doc_estatus on doc_estatus.id = crm_proyecto.id_doc_estatus
                inner join public.cliente on cliente.id = crm_proyecto.id_cliente
                inner join public.rh_empleado on rh_empleado.id = crm_proyecto.id_rh_empleado
                left join public.crm_proyecto_tarea on crm_proyecto_tarea.id_crm_proyecto = crm_proyecto.id
                left join public.conf_registro_patronal on conf_registro_patronal.id = crm_proyecto.id_conf_registro_patronal
            where
                crm_proyecto.codigo || replace(replace(crm_proyecto.descripcion, ',', ''), '.','') || cliente.nombre || cliente.paterno || cliente.materno
                ilike '%' || replace(replace(_descripcion, ',', ''), '.','') || '%'
                and crm_proyecto.id in(
                    select id_crm_proyecto
                    from public.rh_empleado_crm_proyecto
                    where id_rh_empleado = _id_rh_empleado
                )
                and crm_proyecto.id_doc_estatus in(
                    select array_a_registro::bigint
                    from public.array_a_registro(cast('{' || (select cadena from public.cfg_documento where id = 372) || '}' as varchar[]))
                )
                and crm_proyecto.id_cliente not in(select valor from public.cfg_documento where id = 300)		-- Cliente de Mostrador
            group by
                doc_tipo.id,
                crm_proyecto.id,
                crm_proyecto_tipo.id,
                doc_estatus.id,
                cliente.id,
                rh_empleado.id,
                conf_registro_patronal.id
            order by
                crm_proyecto.fecha_final - current_date desc
	    ) as datos
	into Resultado;
    --==================================================================================================================
    -- Retornamos la información en formato JSon
    --==================================================================================================================
    return json_build_object(
        'datos', coalesce(Resultado, '[]'),
        'columnas', json_build_array(
            json_build_object('name', 'posicion', 'prop', 'posicion', 'frozen', true, 'width', 30),
            json_build_object('name', 'Folio', 'prop', 'folio', 'frozen', true, 'btnDetalle', true),
            json_build_object('name', 'Registro', 'prop', 'registro', 'frozen', true),
            json_build_object('name', 'Descripcion', 'prop', 'descripcion', 'frozen', true, 'btnProyecto', true, 'width', 300),
            json_build_object('name', 'Cliente', 'prop', 'cliente', 'width', 300),
            json_build_object('name', 'Inicia', 'prop', 'fecha_inicial'),
            json_build_object('name', 'Termina', 'prop', 'fecha_final'),
            json_build_object('name', 'eficiencia', 'prop', 'eficiencia'),
            json_build_object('name', 'estatus', 'prop', 'estatus'),
            json_build_object('name', 'tipo', 'prop', 'tipo'),
            json_build_object('name', 'Costo Estatus', 'prop', 'costo_estatus')
        )
    );
END;
$$;