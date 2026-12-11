DROP MATERIALIZED VIEW vm_agricola_geo;

CREATE MATERIALIZED VIEW vm_agricola_geo AS
WITH produccion_municipal AS (
    SELECT
        sa.anio,
        sa.municipio_id,
        SUM(sa.valor_produccion) / 1000.0 AS valor_produccion_total_mdp,
        SUM(sa.sup_sembrada) AS superficie_sembrada_total_ha,
        SUM(sa.sup_cosechada) AS superficie_cosechada_total_ha,
        SUM(sa.sup_siniestrada) AS superficie_siniestrada_total_ha
    FROM stg_agricola AS sa
    WHERE sa.entidad_id = 14
    GROUP BY
        sa.anio,
        sa.municipio_id
),
anios AS (
    SELECT DISTINCT anio
    FROM produccion_municipal
),
base AS (
    -- Panel completo: los 125 municipios de Jalisco en cada año, haya o no dato
    SELECT a.anio, m.*
    FROM cvegeo_municipalities AS m
    CROSS JOIN anios AS a
    WHERE m.cve_ent = 14
)
SELECT
    (ROW_NUMBER() OVER (ORDER BY b.anio, b.cvegeo))::integer AS fid,
    make_date(b.anio, 1, 1) AS fecha_periodo_seleccion,
    LPAD(b.cve_ent::text, 2, '0')::varchar(2) AS cve_ent,
    b.nom_ent AS entidad,
    LPAD(b.cvegeo::text, 5, '0')::varchar(5) AS cvegeo_municipio,
    b.nomgeo AS municipio,
    pm.valor_produccion_total_mdp,
    pm.superficie_sembrada_total_ha,
    pm.superficie_cosechada_total_ha,
    pm.superficie_siniestrada_total_ha,
    b.geom_iieg,
    b.geom_inegi
FROM base AS b
LEFT JOIN produccion_municipal AS pm
    ON pm.municipio_id = b.cve_mun
    AND pm.anio = b.anio
ORDER BY fecha_periodo_seleccion, cvegeo_municipio
WITH NO DATA;

CREATE UNIQUE INDEX ix_vm_agricola_geo_fid
    ON vm_agricola_geo (fid);

CREATE UNIQUE INDEX ux_vm_agricola_geo_fecha_cvegeo_municipio
    ON vm_agricola_geo (fecha_periodo_seleccion, cvegeo_municipio);

CREATE INDEX ix_vm_agricola_geo_geom_iieg
    ON vm_agricola_geo USING GIST (geom_iieg);

CREATE INDEX ix_vm_agricola_geo_geom_inegi
    ON vm_agricola_geo USING GIST (geom_inegi);

COMMENT ON MATERIALIZED VIEW vm_agricola_geo IS
    'Produccion agricola municipal anual de Jalisco, para consumo GIS.';
COMMENT ON COLUMN vm_agricola_geo.fid IS
    'Identificador unico y no nulo de la fila anual-municipal (row_number por anio y cvegeo).';
COMMENT ON COLUMN vm_agricola_geo.fecha_periodo_seleccion IS
    'Fecha anual de referencia de la produccion agricola.';
COMMENT ON COLUMN vm_agricola_geo.cve_ent IS
    'Clave INEGI de la entidad federativa.';
COMMENT ON COLUMN vm_agricola_geo.entidad IS
    'Nombre de la entidad federativa.';
COMMENT ON COLUMN vm_agricola_geo.cvegeo_municipio IS
    'Clave INEGI del municipio.';
COMMENT ON COLUMN vm_agricola_geo.municipio IS
    'Nombre oficial del municipio.';
COMMENT ON COLUMN vm_agricola_geo.valor_produccion_total_mdp IS
    'Valor total de la produccion en millones de pesos corrientes; NULL si no hay dato.';
COMMENT ON COLUMN vm_agricola_geo.superficie_sembrada_total_ha IS
    'Superficie total sembrada en hectareas; NULL si no hay dato.';
COMMENT ON COLUMN vm_agricola_geo.superficie_cosechada_total_ha IS
    'Superficie total cosechada en hectareas; NULL si no hay dato.';
COMMENT ON COLUMN vm_agricola_geo.superficie_siniestrada_total_ha IS
    'Superficie total siniestrada en hectareas; NULL si no hay dato.';
COMMENT ON COLUMN vm_agricola_geo.geom_iieg IS
    'Geometria municipal del marco geoestadistico IIEG, SRID 6368.';
COMMENT ON COLUMN vm_agricola_geo.geom_inegi IS
    'Geometria municipal del marco geoestadistico INEGI, SRID 6368.';
