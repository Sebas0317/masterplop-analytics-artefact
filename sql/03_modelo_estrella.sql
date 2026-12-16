-- 03 modelo estrella

CREATE OR REPLACE TABLE dim_card AS
SELECT
    card_id,
    product_name,
    product_type,
    ctry_card,
    CASE
        WHEN ctry_card IN (
            'Argentina', 'Bolivia', 'Brasil', 'Chile', 'Colombia',
            'Ecuador', 'Paraguay', 'Perú', 'Uruguay'
        ) THEN 1
        ELSE 0
    END AS es_sudamerica
FROM stg_transacciones
GROUP BY 1, 2, 3, 4;

CREATE OR REPLACE TABLE dim_mcg AS
SELECT
    mcg_id,
    mcg_name,
    1 AS en_catalogo
FROM stg_mcg
UNION ALL
SELECT
    35 AS mcg_id,
    'Sin categoría (MCG 35)' AS mcg_name,
    0 AS en_catalogo;

CREATE OR REPLACE TABLE dim_date AS
SELECT
    fecha::DATE AS date_key,
    EXTRACT(YEAR FROM fecha)::INTEGER AS anio,
    EXTRACT(QUARTER FROM fecha)::INTEGER AS trimestre_num,
    CAST(EXTRACT(YEAR FROM fecha) AS VARCHAR) || '-Q' ||
        CAST(EXTRACT(QUARTER FROM fecha) AS VARCHAR) AS trimestre,
    EXTRACT(MONTH FROM fecha)::INTEGER AS mes_num,
    STRFTIME(fecha, '%Y-%m') AS anio_mes
FROM range(DATE '2024-01-01', DATE '2024-07-01', INTERVAL 1 DAY) AS t(fecha);

CREATE OR REPLACE TABLE fact_transacciones AS
SELECT
    ROW_NUMBER() OVER (
        ORDER BY card_id, prch_date, prch_time, amt, mrch, mcg_id
    ) AS txn_id,
    card_id,
    mcg_id,
    prch_date AS date_key,
    prch_time,
    mrch,
    amt,
    is_contactless,
    ctry_mrch,
    es_compra_valida,
    es_internacional
FROM stg_transacciones;

-- control
SELECT
    (SELECT COUNT(*) FROM fact_transacciones) AS filas_fact,
    (SELECT COUNT(*) FROM dim_card) AS tarjetas_dim,
    (SELECT COUNT(*) FROM dim_mcg) AS mcg_dim,
    (SELECT COUNT(*) FROM dim_date) AS dias_dim;

-- salida a parquet
COPY dim_card           TO 'data/model/dim_card.parquet'           (FORMAT PARQUET);
COPY dim_date           TO 'data/model/dim_date.parquet'           (FORMAT PARQUET);
COPY dim_mcg            TO 'data/model/dim_mcg.parquet'            (FORMAT PARQUET);
COPY fact_transacciones TO 'data/model/fact_transacciones.parquet' (FORMAT PARQUET);
