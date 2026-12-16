-- 01 revision de datos
INSTALL excel;
LOAD excel;

-- correr desde la raiz del proyecto
CREATE OR REPLACE VIEW v_raw AS
SELECT *
FROM read_csv_auto('data/raw/db_transac.csv');

-- conteo general
SELECT
    COUNT(*) AS filas,
    COUNT(DISTINCT card_id) AS tarjetas_unicas,
    COUNT(*) - COUNT(card_id) AS nulos_card_id,
    COUNT(*) - COUNT(product_name) AS nulos_product_name,
    COUNT(*) - COUNT(product_type) AS nulos_product_type,
    COUNT(*) - COUNT(amt) AS nulos_amt,
    COUNT(*) - COUNT(is_xb) AS nulos_is_xb,
    COUNT(*) - COUNT(is_contactless) AS nulos_is_contactless,
    COUNT(*) - COUNT(prch_date) AS nulos_prch_date,
    COUNT(*) - COUNT(prch_time) AS nulos_prch_time,
    COUNT(*) - COUNT(ctry_card) AS nulos_ctry_card,
    COUNT(*) - COUNT(ctry_mrch) AS nulos_ctry_mrch,
    COUNT(*) - COUNT(mrch) AS nulos_mrch,
    COUNT(*) - COUNT(mcg_id) AS nulos_mcg_id
FROM v_raw; 

-- duplicados
SELECT
    (SELECT COUNT(*) FROM v_raw)
    - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM v_raw)) AS filas_duplicadas_exactas;

-- tipo de producto
SELECT
    product_type,
    COUNT(*) AS transacciones,
    COUNT(DISTINCT card_id) AS tarjetas
FROM v_raw
GROUP BY 1
ORDER BY 2 DESC;

-- portafolio
SELECT
    product_name,
    COUNT(*) AS transacciones,
    COUNT(DISTINCT card_id) AS tarjetas
FROM v_raw
GROUP BY 1
ORDER BY 1;

-- paises emisor y comercio
SELECT 'ctry_card' AS campo, ctry_card AS pais, COUNT(*) AS transacciones
FROM v_raw
GROUP BY 1, 2
UNION ALL
SELECT 'ctry_mrch' AS campo, ctry_mrch AS pais, COUNT(*) AS transacciones
FROM v_raw
GROUP BY 1, 2
ORDER BY 1, 2;

-- formatos de fecha y hora
SELECT
    CASE WHEN prch_date LIKE '%/%' THEN 'DD/MM/YYYY' ELSE 'DD-MM-YYYY' END AS formato_fecha,
    COUNT(*) AS filas
FROM v_raw
GROUP BY 1;

SELECT
    CASE WHEN prch_time LIKE '%:%' THEN 'HH:MM:SS' ELSE 'HH.MM.SS' END AS formato_hora,
    COUNT(*) AS filas
FROM v_raw
GROUP BY 1;

-- conversion de fechas y rango
SELECT
    MIN(STRPTIME(REPLACE(prch_date, '-', '/'), '%d/%m/%Y')::DATE) AS fecha_min,
    MAX(STRPTIME(REPLACE(prch_date, '-', '/'), '%d/%m/%Y')::DATE) AS fecha_max,
    COUNT(*) - COUNT(TRY_STRPTIME(REPLACE(prch_date, '-', '/'), '%d/%m/%Y')) AS fechas_invalidas
FROM v_raw;

-- volumen mensual
SELECT
    DATE_TRUNC('month', STRPTIME(REPLACE(prch_date, '-', '/'), '%d/%m/%Y')::DATE) AS mes,
    COUNT(*) AS transacciones
FROM v_raw
GROUP BY 1
ORDER BY 1;

-- montos
SELECT
    COUNT(*) AS filas,
    SUM(CASE WHEN amt < 0 THEN 1 ELSE 0 END) AS montos_negativos,
    SUM(CASE WHEN amt = 0 THEN 1 ELSE 0 END) AS montos_cero,
    SUM(CASE WHEN amt > 0 THEN 1 ELSE 0 END) AS montos_positivos,
    ROUND(MIN(amt), 2) AS monto_min,
    ROUND(MAX(amt), 2) AS monto_max,
    ROUND(AVG(amt), 2) AS monto_promedio
FROM v_raw;

-- negativos por mes
SELECT
    DATE_TRUNC('month', STRPTIME(REPLACE(prch_date, '-', '/'), '%d/%m/%Y')::DATE) AS mes,
    COUNT(*) AS transacciones,
    SUM(CASE WHEN amt < 0 THEN 1 ELSE 0 END) AS negativos,
    ROUND(100.0 * SUM(CASE WHEN amt < 0 THEN 1 ELSE 0 END) / COUNT(*), 3) AS pct_negativos
FROM v_raw
GROUP BY 1
ORDER BY 1;

-- mcg fuera del catalogo
SELECT
    mcg_id,
    COUNT(*) AS transacciones,
    ROUND(SUM(amt), 2) AS monto
FROM v_raw
WHERE mcg_id NOT IN (
    SELECT CAST(mcg AS INTEGER)
    FROM read_xlsx('data/raw/mcg_list.xlsx')
    WHERE mcg IS NOT NULL
)
GROUP BY 1;

-- is_xb vs comparacion real de paises
WITH paises_limpios AS (
    SELECT
        is_xb,
        CASE ctry_card
            WHEN 'Brazil' THEN 'Brasil'
            WHEN 'Mexico' THEN 'México'
            WHEN 'Panama' THEN 'Panamá'
            WHEN 'Peru' THEN 'Perú'
            WHEN 'Republica Dominicana' THEN 'República Dominicana'
            ELSE ctry_card
        END AS pais_tarjeta,
        CASE ctry_mrch
            WHEN 'Brazil' THEN 'Brasil'
            WHEN 'Mexico' THEN 'México'
            WHEN 'Panama' THEN 'Panamá'
            WHEN 'Peru' THEN 'Perú'
            WHEN 'Republica Dominicana' THEN 'República Dominicana'
            ELSE ctry_mrch
        END AS pais_comercio
    FROM v_raw
)
SELECT
    CASE WHEN is_xb = 1 THEN 'is_xb = 1' ELSE 'is_xb = 0' END AS flag,
    CASE WHEN pais_tarjeta = pais_comercio THEN 'mismo país' ELSE 'país distinto' END AS comparacion_real,
    COUNT(*) AS transacciones
FROM paises_limpios
GROUP BY 1, 2
ORDER BY 1, 2;

-- verificar si los negativos corresponden a reversos exactos de compras positivas
SELECT COUNT(*) AS negativos_con_compra_par
FROM v_raw AS neg
INNER JOIN v_raw AS pos
    ON neg.card_id = pos.card_id
   AND neg.mrch = pos.mrch
   AND ABS(neg.amt) = pos.amt
WHERE neg.amt < 0
  AND pos.amt > 0;
