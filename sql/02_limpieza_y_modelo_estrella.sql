-- 02 Limpieza y preparacion de tablas base


INSTALL excel;
LOAD excel;

-- Catalogo MCG limpio (1 a 25). El codigo 35 se agrega despues en dim_mcg.
CREATE OR REPLACE TABLE stg_mcg AS
SELECT
    CAST(mcg AS INTEGER) AS mcg_id,
    TRIM(mcg_name) AS mcg_name
FROM read_xlsx('data/raw/mcg_list.xlsx')
WHERE mcg IS NOT NULL;

-- Transacciones limpias. Se conservan los montos negativos para poder medir
-- sensibilidad; se marcan con es_compra_valida y se filtran en la capa de negocio.
CREATE OR REPLACE TABLE stg_transacciones AS
WITH base_limpia AS (
    SELECT
        card_id,
        TRIM(product_name) AS product_name,
        CASE
            WHEN LOWER(TRIM(product_type)) IN ('credit', 'credito', 'crédito') THEN 'Crédito'
            WHEN LOWER(TRIM(product_type)) IN ('debit', 'debito', 'débito') THEN 'Débito'
            ELSE 'Otro'
        END AS product_type,
        CAST(amt AS DECIMAL(12,2)) AS amt,
        is_contactless,
        TRY_STRPTIME(REPLACE(prch_date, '-', '/'), '%d/%m/%Y')::DATE AS prch_date,
        TRY_CAST(REPLACE(prch_time, '.', ':') AS TIME) AS prch_time,
        CASE TRIM(ctry_card)
            WHEN 'Brazil' THEN 'Brasil'
            WHEN 'Mexico' THEN 'México'
            WHEN 'Panama' THEN 'Panamá'
            WHEN 'Peru' THEN 'Perú'
            WHEN 'Republica Dominicana' THEN 'República Dominicana'
            ELSE TRIM(ctry_card)
        END AS ctry_card,
        CASE TRIM(ctry_mrch)
            WHEN 'Brazil' THEN 'Brasil'
            WHEN 'Mexico' THEN 'México'
            WHEN 'Panama' THEN 'Panamá'
            WHEN 'Peru' THEN 'Perú'
            WHEN 'Republica Dominicana' THEN 'República Dominicana'
            ELSE TRIM(ctry_mrch)
        END AS ctry_mrch,
        TRIM(mrch) AS mrch,
        mcg_id
    FROM read_csv_auto('data/raw/db_transac.csv')
)
SELECT
    *,
    CASE WHEN amt > 0 THEN 1 ELSE 0 END AS es_compra_valida,
    CAST(EXTRACT(YEAR FROM prch_date) AS VARCHAR) || '-Q' ||
        CAST(EXTRACT(QUARTER FROM prch_date) AS VARCHAR) AS trimestre,
    CASE
        WHEN ctry_card IS NULL OR ctry_mrch IS NULL THEN NULL
        WHEN ctry_card <> ctry_mrch THEN 1
        ELSE 0
    END AS es_internacional,
    -- Sudamerica por pais emisor de la tarjeta (criterio del KPI 3).
    CASE
        WHEN ctry_card IN (
            'Argentina', 'Bolivia', 'Brasil', 'Chile', 'Colombia',
            'Ecuador', 'Paraguay', 'Perú', 'Uruguay'
        ) THEN 1
        ELSE 0
    END AS es_sudamerica
FROM base_limpia;

-- Validacion: 2,400,000 filas, 2,397,600 compras validas, 17 paises emisores.
SELECT
    COUNT(*) AS filas,
    COUNT(*) FILTER (WHERE es_compra_valida = 1) AS compras_validas,
    COUNT(*) FILTER (WHERE product_type = 'Otro') AS otros,
    COUNT(*) FILTER (WHERE prch_date IS NULL) AS fechas_nulas,
    COUNT(*) FILTER (WHERE prch_time IS NULL) AS horas_nulas,
    COUNT(DISTINCT ctry_card) AS paises_emisor
FROM stg_transacciones;

SELECT
    product_type,
    COUNT(*) AS transacciones,
    COUNT(*) FILTER (WHERE es_compra_valida = 1) AS compras_validas
FROM stg_transacciones
GROUP BY 1
ORDER BY 1;

-- Exportar tablas para PBI
COPY stg_mcg           TO 'data/model/stg_mcg.parquet'           (FORMAT PARQUET);
COPY stg_transacciones TO 'data/model/stg_transacciones.parquet' (FORMAT PARQUET);
