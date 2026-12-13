/*
tabla para tener registro de los comprobantes de recepción de pago que se marcaron como PAGADAS en un 
movimiento financiero de cobro cliente, aqui se almacena el XML ya timbrado y es utilizado para descargar 
o enviar por correo al cliente

Se tiene un trigger el cual al insertar un registro y un archivo (columna archivo) en esta tabla, 
extrae del XML los datos del timbre fiscal digital y los almacena en la misma tabla.
*/

create table fin_movimiento_recepcion_pago
(
	id bigserial
		primary key,
	id_fin_movimiento_encabezado bigint not null
		constraint uq_id_fin_movimiento_encabezado
			unique
		constraint fk_id_fin_movimiento_encabezado
			references fin_movimiento_encabezado match full,
	archivo bytea,
	uuid varchar,
	nombre varchar,
	observaciones varchar,
	cadena varchar,
	sello varchar,
	certificado varchar,
	sellocfd varchar,
	nocertificadosat varchar,
	sellosat varchar,
	fechatimbrado timestamp,
	acuse varchar,
	version varchar,
	cadenasat varchar,
	acuse_cancela text,
	estatus_cancela varchar,
	rfc_proveedor varchar(12),
	fecha_cancela timestamp,
	estatus_cancelacion varchar,
	estado_documento varchar,
	fecha_consulta varchar
);


create trigger trg_finanzas_insert_cfdi_sat
	before insert
	on fin_movimiento_recepcion_pago
	for each row
	execute procedure finanzas.set_cfdi_xml();


create function set_cfdi_xml() returns trigger
	language plpgsql
as $$
DECLARE
    xml_text TEXT;
    v_uuid TEXT;
    v_sellocfd TEXT;
    v_sellosat TEXT;
    v_nocertificadosat TEXT;
    v_fechatimbrado TIMESTAMP;
    v_rfcprov TEXT;
    v_version TEXT;
    v_cadena TEXT;
    v_cadenasat TEXT;
    v_sello TEXT;
    v_certificado TEXT;
    xslt_cfdi TEXT;
    xslt_tfd TEXT;
BEGIN
    -- Convertir el XML de bytea a texto
    xml_text := convert_from(NEW.archivo, 'UTF8');

    -- Obtener hojas de estilo XSLT desde la base de datos
    SELECT convert_from(imagen, 'UTF8') INTO xslt_cfdi
    FROM conf_empresa_imagen
    WHERE descripcion = 'cadenaoriginal_basico';

    IF xslt_cfdi IS NULL THEN
        RAISE EXCEPTION 'XSLT "cadenaoriginal_4" no encontrada en conf_empresa_imagen';
    END IF;

    SELECT convert_from(imagen, 'UTF8') INTO xslt_tfd
    FROM conf_empresa_imagen
    WHERE descripcion = 'cadenaoriginal_tfd';

    IF xslt_tfd IS NULL THEN
        RAISE EXCEPTION 'XSLT "cadenaoriginal_tfd" no encontrada en conf_empresa_imagen';
    END IF;

    -- Generar cadenas originales
    v_cadena := xslt_process(xml_text, xslt_cfdi);
    v_cadenasat := xslt_process(xml_text, xslt_tfd);

    -- Extraer datos del timbre fiscal digital
    SELECT
        (xpath('//tfd:TimbreFiscalDigital/@UUID',     xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text,
        (xpath('//tfd:TimbreFiscalDigital/@SelloCFD',  xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text,
        (xpath('//tfd:TimbreFiscalDigital/@SelloSAT',  xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text,
        (xpath('//tfd:TimbreFiscalDigital/@NoCertificadoSAT', xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text,
        (xpath('//tfd:TimbreFiscalDigital/@FechaTimbrado',    xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text::timestamp,
        (xpath('//tfd:TimbreFiscalDigital/@RfcProvCertif',     xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text,
        (xpath('//tfd:TimbreFiscalDigital/@Version',           xmlparse(document xml_text), ARRAY[['tfd', 'http://www.sat.gob.mx/TimbreFiscalDigital']]))[1]::text
    INTO
        v_uuid, v_sellocfd, v_sellosat, v_nocertificadosat, v_fechatimbrado, v_rfcprov, v_version;

    -- Extraer sello y certificado del nodo raíz cfdi:Comprobante
    SELECT
        (xpath('/cfdi:Comprobante/@Sello',        xmlparse(document xml_text), ARRAY[['cfdi', 'http://www.sat.gob.mx/cfd/4']]))[1]::text,
        (xpath('/cfdi:Comprobante/@Certificado',  xmlparse(document xml_text), ARRAY[['cfdi', 'http://www.sat.gob.mx/cfd/4']]))[1]::text
    INTO
        v_sello, v_certificado;

    -- Asignar valores al registro NEW
    NEW.uuid := replace(v_uuid, '"', '');
    NEW.sellocfd := replace(v_sellocfd, '"', '');
    NEW.sellosat := replace(v_sellosat, '"', '');
    NEW.nocertificadosat := replace(v_nocertificadosat, '"', '');
    NEW.fechatimbrado := v_fechatimbrado;
    NEW.rfc_proveedor := replace(v_rfcprov, '"', '');
    NEW.version := replace(v_version, '"', '');
    NEW.cadena := v_cadena;
    NEW.cadenasat := v_cadenasat;
    NEW.sello := replace(v_sello, '"', '');
    NEW.certificado := replace(v_certificado, '"', '');

    RETURN NEW;
END;
$$;