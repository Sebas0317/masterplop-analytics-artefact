-- 05 campana cashback chile mayo 2024

CREATE OR REPLACE VIEW vw_campana_mayo AS
SELECT
    f.card_id,
    f.ctry_mrch,
    f.mcg_id,
    f.amt,
    f.es_compra_valida
FROM fact_transacciones AS f
INNER JOIN dim_card AS c ON f.card_id = c.card_id
WHERE c.ctry_card = 'Chile'
  AND c.product_type = 'Crédito'
  AND f.ctry_mrch <> 'Chile'
  AND f.date_key BETWEEN DATE '2024-05-01' AND DATE '2024-05-31';

-- una fila por tarjeta
CREATE OR REPLACE TABLE campana_mayo_tarjetas AS
WITH por_tarjeta AS (
    SELECT
        card_id,
        SUM(CASE WHEN es_compra_valida = 1 THEN amt ELSE 0 END) AS gasto_elegible,
        SUM(amt) AS gasto_neto,
        COUNT(*) FILTER (WHERE es_compra_valida = 1) AS transacciones
    FROM vw_campana_mayo
    GROUP BY 1
)
SELECT
    card_id,
    gasto_elegible,
    gasto_neto,
    transacciones,
    gasto_elegible * 0.07 AS cashback_sin_tope,
    LEAST(gasto_elegible * 0.07, 50) AS cashback_final,
    CASE WHEN gasto_elegible * 0.07 >= 50 THEN 1 ELSE 0 END AS en_tope
FROM por_tarjeta
WHERE gasto_elegible > 0;

-- resultado
SELECT
    COUNT(*) AS tarjetas_impactadas,
    SUM(en_tope) AS tarjetas_en_tope,
    ROUND(100.0 * SUM(en_tope) / COUNT(*), 2) AS pct_tarjetas_en_tope,
    ROUND(SUM(gasto_elegible), 2) AS gasto_elegible_usd,
    ROUND(SUM(cashback_sin_tope), 2) AS costo_bruto_sin_tope_usd,
    ROUND(SUM(cashback_final), 2) AS costo_real_campana_usd,
    ROUND(SUM(cashback_sin_tope - cashback_final), 2) AS ahorro_por_tope_usd,
    ROUND(100.0 * SUM(cashback_final) / SUM(gasto_elegible), 2) AS tasa_efectiva_pct
FROM campana_mayo_tarjetas;

-- sensibilidad con montos netos
SELECT
    COUNT(*) FILTER (WHERE gasto_neto > 0) AS tarjetas_neto,
    ROUND(SUM(CASE WHEN gasto_neto > 0 THEN gasto_neto ELSE 0 END), 2) AS gasto_neto_usd,
    ROUND(SUM(CASE WHEN gasto_neto > 0 THEN gasto_neto * 0.07 ELSE 0 END), 2) AS bruto_neto_usd,
    ROUND(SUM(CASE WHEN gasto_neto > 0 THEN LEAST(gasto_neto * 0.07, 50) ELSE 0 END), 2) AS costo_neto_usd
FROM campana_mayo_tarjetas;

-- top paises destino
SELECT
    ctry_mrch,
    ROUND(SUM(amt), 2) AS gasto,
    ROUND(100.0 * SUM(amt) / SUM(SUM(amt)) OVER (), 2) AS pct
FROM vw_campana_mayo
WHERE es_compra_valida = 1
GROUP BY 1
ORDER BY 2 DESC
LIMIT 5;

-- top categorias
SELECT
    m.mcg_name,
    ROUND(SUM(v.amt), 2) AS gasto,
    ROUND(100.0 * SUM(v.amt) / SUM(SUM(v.amt)) OVER (), 2) AS pct
FROM vw_campana_mayo AS v
LEFT JOIN dim_mcg AS m ON v.mcg_id = m.mcg_id
WHERE v.es_compra_valida = 1
GROUP BY 1
ORDER BY 2 DESC
LIMIT 5;

-- salida para power bi
COPY campana_mayo_tarjetas TO 'data/model/campana_mayo_tarjetas.parquet' (FORMAT PARQUET);
