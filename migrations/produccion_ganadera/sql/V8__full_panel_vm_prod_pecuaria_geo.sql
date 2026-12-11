DROP MATERIALIZED VIEW vm_prod_pecuaria_geo;

CREATE MATERIALIZED VIEW vm_prod_pecuaria_geo AS
WITH produccion_municipal AS (
    SELECT
        sg.anio,
        sg.municipio_id,
        SUM(sg.valor_produccion) / 1000.0 AS valor_produccion_total_mdp
    FROM stg_ganadera AS sg
    INNER JOIN cat_productos AS cp
        ON cp.id = sg.producto_id
    WHERE sg.entidad_id = 14
        AND LOWER(BTRIM(cp.producto)) <> 'ganado en pie'
    GROUP BY
        sg.anio,
        sg.municipio_id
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
    b.geom_iieg,
    b.geom_inegi
FROM base AS b
LEFT JOIN produccion_municipal AS pm
    ON pm.municipio_id = b.cve_mun
    AND pm.anio = b.anio
ORDER BY fecha_periodo_seleccion, cvegeo_municipio
WITH NO DATA;

CREATE UNIQUE INDEX ix_vm_prod_pecuaria_geo_fid
    ON vm_prod_pecuaria_geo (fid);

CREATE UNIQUE INDEX ux_vm_prod_pecuaria_geo_fecha_cvegeo_municipio
    ON vm_prod_pecuaria_geo (fecha_periodo_seleccion, cvegeo_municipio);

CREATE INDEX ix_vm_prod_pecuaria_geo_geom_iieg
    ON vm_prod_pecuaria_geo USING GIST (geom_iieg);

CREATE INDEX ix_vm_prod_pecuaria_geo_geom_inegi
    ON vm_prod_pecuaria_geo USING GIST (geom_inegi);

COMMENT ON MATERIALIZED VIEW vm_prod_pecuaria_geo IS
    'Produccion pecuaria municipal anual de Jalisco, para consumo GIS.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.fid IS
    'Identificador unico y no nulo de la fila anual-municipal (row_number por anio y cvegeo).';
COMMENT ON COLUMN vm_prod_pecuaria_geo.fecha_periodo_seleccion IS
    'Fecha anual de referencia de la produccion pecuaria.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.cve_ent IS
    'Clave INEGI de la entidad federativa.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.entidad IS
    'Nombre de la entidad federativa.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.cvegeo_municipio IS
    'Clave INEGI del municipio.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.municipio IS
    'Nombre oficial del municipio.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.valor_produccion_total_mdp IS
    'Valor total de la produccion en millones de pesos corrientes; excluye Ganado en pie; NULL si no hay dato.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.geom_iieg IS
    'Geometria municipal del marco geoestadistico IIEG, SRID 6368.';
COMMENT ON COLUMN vm_prod_pecuaria_geo.geom_inegi IS
    'Geometria municipal del marco geoestadistico INEGI, SRID 6368.';
