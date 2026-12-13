-- ==================================================================================================================
-- Nombre: stp_nomina_periodo
-- Descripción: Generación del listado de periodos de nomina
-- Autor: Jose Angeles
-- Fecha: 2021-07-18
create or replace function web.stp_nomina_periodo(_descripcion character varying) returns jsonb
	language plpgsql
as $$
declare
	Resultado jsonb;
begin
	--==================================================================================================================
	-- Fecha: 2021-07-18
	-- Nombre: Jose Angeles
	-- Observaciones: Generacion del listado de periodos de nomina
	--==================================================================================================================
	select
		array_to_json(array_agg(row_to_json(datos)))
	from (
		select
			nom_periodo.id,
		    nom_periodo.id_nom_nomina_tipo,
		    nom_periodo.id_rh_tabla,
		    nom_periodo.id_con_periodo,
		    nom_periodo.id_periodo,
		    nom_periodo.id_nom_bimestre,
		    nom_periodo.id_doc_estatus,
		    nom_periodo.ajusta_isr,
		    nom_periodo.isr_normal,
		    nom_periodo.isr_ley,
		    nom_periodo.isr_reglamento,
			nom_periodo.descripcion,
			to_char(nom_periodo.fecha_inicial, 'dd/MM/yyyy') fecha_inicial,
			to_char(nom_periodo.fecha_final, 'dd/MM/yyyy') fecha_final,
			nom_nomina_tipo.descripcion as tipos,
			rh_tabla.descripcion as tablas,
			con_periodo.ejercicio,
			nom_periodo.numero,
			nom_periodo.vivienda,
			periodo.descripcion periodo,
			doc_estatus.descripcion estatus,
			nom_periodo.final
		from nom_periodo
			inner join rh_tabla on rh_tabla.id = nom_periodo.id_rh_tabla
			inner join con_periodo on con_periodo.id = nom_periodo.id_con_periodo
			inner join periodo on periodo.id = nom_periodo.id_periodo
			inner join doc_estatus on doc_estatus.id = nom_periodo.id_doc_estatus
			inner join nom_nomina_tipo on nom_nomina_tipo.id = nom_periodo.id_nom_nomina_tipo
		where
			translate(nom_periodo.descripcion, 'áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ','aeiouAEIOUaeiouAEIOU')
			ilike translate('%' || _descripcion || '%','áéíóúÁÉÍÓÚäëïöüÄËÏÖÜ','aeiouAEIOUaeiouAEIOU')
		order by
			nom_periodo.fecha_inicial,
			nom_periodo.fecha_final
	) datos
	into Resultado;
	--==================================================================================================================
	return Resultado;
end;
$$;