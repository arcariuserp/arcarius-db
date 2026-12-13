-- Retira la version optativa; no revierte datos de reprocesos ya confirmados.
DROP FUNCTION IF EXISTS inventario.set_kardex_reprocesa_v11(bigint, bigint);
