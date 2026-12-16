# Hallazgos de calidad de datos

Revisión sobre `data/raw/db_transac.csv` (2,400,000 filas) y `data/raw/mcg_list.xlsx` usando DuckDB. Las consultas están en `sql/01_auditoria_calidad_datos.sql`.

| # | Hallazgo | Evidencia (consulta) | Decisión |
|---|---|---|---|
| 1 | Sin nulos ni duplicados exactos | 2,400,000 filas, 59,997 tarjetas únicas, 0 nulos en los 12 campos, 0 filas duplicadas | No deduplicar |
| 2 | `product_type` con 6 variantes | Credit 1,022,912; Credito 654,147; Crédito 363,900; Debit 193,380; Debito 117,039; Débito 48,622 | Homologar a Crédito / Débito |
| 3 | Países con alias | 22 strings por campo para 17 países reales: Brazil/Brasil, Mexico/México, Panama/Panamá, Peru/Perú, Republica Dominicana/República Dominicana | Homologar a 17 países |
| 4 | Fechas y horas con separadores mixtos | 1,919,104 fechas DD/MM/YYYY y 480,896 DD-MM-YYYY; 1,919,650 horas HH:MM:SS y 480,350 HH.MM.SS. Rango 2024-01-01 a 2024-06-30, 0 inválidas | `REPLACE` + `STRPTIME` / `CAST` |
| 5 | 2,400 montos negativos sin devolución asociada | 0.10% de las filas, 0 coincidencias con una compra previa de la misma tarjeta, comercio y monto absoluto; se reparten ~0.1% en cada mes | Filtrar `amt > 0` y reportar sensibilidad |
| 6 | `mcg_id` 35 fuera del catálogo | 12,000 filas (0.50%), USD 2,172,188.10; `mcg_list.xlsx` solo tiene mcg del 1 al 25 | `LEFT JOIN` + categoría 'Sin categoría (MCG 35)' |
| 7 | `is_xb` no coincide con `ctry_card` vs `ctry_mrch` | Ya con países homologados: 1,296,187 compras internacionales con `is_xb = 0` y 144,264 compras nacionales con `is_xb = 1` | Descartar `is_xb`, recalcular como `ctry_card <> ctry_mrch` |

## Notas

- El punto 7 cambia según se homologue o no. Si se comparan los nombres crudos da 1,339,977 internacionales con `is_xb = 0` y 107,802 nacionales con `is_xb = 1`; esos números mezclan alias como `Brazil` y `Brasil`. Con los 17 países homologados quedan 1,296,187 y 144,264, que es la cifra que uso como referencia.
- Los negativos se dejan pasar en staging, marcados, y se excluyen recién en las consultas de negocio. Así se puede medir cuánto cambia el resultado si se netean como devoluciones.
- El catálogo de MCG no tiene el código 35. No conviene hacer `INNER JOIN` porque se perdería ese 0.5% del gasto; se resuelve con `LEFT JOIN` y una categoría explícita.
- `product_type` no trae ningún registro de Prepago, aunque el diccionario lo menciona como tipo válido.
