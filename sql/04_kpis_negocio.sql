-- 04 kpis

-- 1: tarjetas activas por tipo de producto y trimestre
SELECT
    d.trimestre,
    c.product_type,
    COUNT(DISTINCT f.card_id) AS tarjetas_activas
FROM fact_transacciones AS f
INNER JOIN dim_date AS d ON f.date_key = d.date_key
INNER JOIN dim_card AS c ON f.card_id = c.card_id
WHERE f.es_compra_valida = 1
GROUP BY 1, 2
ORDER BY 1, 2;

-- 2: gasto por tarjeta de credito y ticket promedio
SELECT
    d.trimestre,
    COUNT(DISTINCT f.card_id) AS tarjetas_activas,
    ROUND(SUM(f.amt), 2) AS gasto_total,
    ROUND(SUM(f.amt) / COUNT(DISTINCT f.card_id), 2) AS gasto_promedio_tarjeta,
    ROUND(AVG(f.amt), 2) AS ticket_promedio_transaccion,
    ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT f.card_id), 2) AS transacciones_por_tarjeta
FROM fact_transacciones AS f
INNER JOIN dim_date AS d ON f.date_key = d.date_key
INNER JOIN dim_card AS c ON f.card_id = c.card_id
WHERE f.es_compra_valida = 1
  AND c.product_type = 'Crédito'
GROUP BY 1
ORDER BY 1;

-- 3: ticket de credito por producto en sudamerica
SELECT
    c.product_name,
    COUNT(*) AS transacciones,
    COUNT(DISTINCT f.card_id) AS tarjetas,
    ROUND(AVG(f.amt), 2) AS ticket_promedio
FROM fact_transacciones AS f
INNER JOIN dim_card AS c ON f.card_id = c.card_id
WHERE f.es_compra_valida = 1
  AND c.product_type = 'Crédito'
  AND c.es_sudamerica = 1
GROUP BY 1
ORDER BY 1;

-- 4: top 10 mcg por gasto
WITH gasto_mcg AS (
    SELECT
        f.mcg_id,
        m.mcg_name,
        SUM(f.amt) AS gasto
    FROM fact_transacciones AS f
    LEFT JOIN dim_mcg AS m ON f.mcg_id = m.mcg_id
    WHERE f.es_compra_valida = 1
    GROUP BY 1, 2
),
gasto_total AS (
    SELECT SUM(amt) AS total
    FROM fact_transacciones
    WHERE es_compra_valida = 1
)
SELECT
    g.mcg_id,
    COALESCE(g.mcg_name, 'Sin categoría') AS mcg_name,
    ROUND(g.gasto, 2) AS gasto,
    ROUND(100.0 * g.gasto / t.total, 2) AS pct_gasto
FROM gasto_mcg AS g
CROSS JOIN gasto_total AS t
ORDER BY g.gasto DESC
LIMIT 10;

-- 5: gasto contactless por pais emisor
SELECT
    c.ctry_card,
    ROUND(SUM(f.amt), 2) AS gasto_total,
    ROUND(
        100.0 * SUM(f.amt) FILTER (WHERE f.is_contactless = 1) / SUM(f.amt),
        2
    ) AS pct_contactless
FROM fact_transacciones AS f
INNER JOIN dim_card AS c ON f.card_id = c.card_id
WHERE f.es_compra_valida = 1
GROUP BY 1
ORDER BY 3 DESC;
