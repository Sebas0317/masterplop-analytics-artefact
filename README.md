# Desafío Analytics Engineer · Masterplop

Este repo es mi entrega para el desafío de Analytics Engineer de Masterplop. La idea era responder cinco preguntas de negocio sobre el comportamiento de los usuarios de tarjetas y armar un dashboard de dos páginas con los resultados. Lo hice con DuckDB, SQL y Power BI.

El dataset tiene 2.400.000 transacciones de 59.997 tarjetas entre enero y junio de 2024, en 17 países. No venía limpio: los tipos de producto estaban escritos de seis formas distintas, los países tenían alias, las fechas mezclaban dos formatos y había 2.400 montos negativos sin devolución asociada. La primera parte del trabajo fue dejar eso en un modelo confiable y documentar cada decisión; la segunda, responder las preguntas y armar el dashboard.

## Las preguntas y sus respuestas

| Pregunta | Respuesta |
|---|---|
| ¿Cómo evolucionan las tarjetas activas por producto? | Crédito pasa de 46.747 a 51.037 entre Q1 y Q2; débito de 8.224 a 8.960. |
| ¿Cuánto gasta y ticket promedio tiene el crédito? | Gasto por tarjeta sube de USD 3.232,46 a USD 5.024,57; ticket de USD 169,38 a USD 223,61. |
| ¿Cómo se comporta el ticket por producto en Sudamérica? | Sube de forma monotónica de P1 (USD 67,72) a P5 (USD 1.010,47). |
| ¿Dónde se concentra el gasto por categoría? | El Top 4 de MCG explica ~63% del gasto y el Top 10 ~91,5%. |
| ¿Qué tan extendido está el contacto (contactless)? | Dos clústeres: 5 países cerca del 70% y 12 países cerca del 20%. |

Y la pregunta transversal de la campaña:

| Campaña cashback mayo 2024 | Resultado |
|---|---|
| Costo total del cashback | **USD 178.608,19** |
| Tarjetas impactadas | **4.029** |
| Tarjetas que alcanzaron el tope | **2.681** (66,54%) |
| Gasto elegible | **USD 7.327.231,90** |
| Cashback sin tope | **USD 512.906,23** |
| Ahorro por el tope | **USD 334.298,04** |
| Tasa efectiva real | **2,44%** (vs. 7% nominal) |

## Cómo está armado

```text
data/raw/db_transac.csv
        │
        ├─ 01_auditoria_calidad_datos.sql   → perfilado y hallazgos
        ├─ 02_limpieza_staging.sql          → stg_transacciones, stg_mcg
        ├─ 03_modelo_estrella.sql           → fact_transacciones + dim_card, dim_date, dim_mcg
        ├─ 04_kpis_negocio.sql              → 5 KPIs
        └─ 05_cashback_campana.sql          → campana_mayo_tarjetas
                        │
                        └─ export a parquet → Power BI
```

El grano del hecho es una transacción. La campaña se calcula aparte, con una fila por tarjeta, porque el tope de USD 50 es por tarjeta y no por transacción: primero sumo el gasto elegible del mes, aplico el 7% y después recorto con `LEAST(..., 50)`. Si el tope se aplicara por transacción, el costo sería otro.

## Los datos y lo que encontré

El detalle completo está en [`docs/hallazgos_calidad.md`](docs/hallazgos_calidad.md) y las consultas en [`sql/01_auditoria_calidad_datos.sql`](sql/01_auditoria_calidad_datos.sql). En resumen:

| Hallazgo | Decisión |
|---|---|
| `product_type` con 6 variantes (Credit, Credito, Crédito…) | Homologar a Crédito / Débito |
| Países con alias (Brazil/Brasil, México/Mexico…) | Homologar a 17 países |
| Fechas DD/MM/YYYY y DD-MM-YYYY mezcladas | `REPLACE` + `STRPTIME` |
| 2.400 montos negativos sin compra par | Conservar en staging, filtrar `amt > 0` en negocio y reportar sensibilidad |
| `mcg_id` 35 fuera del catálogo (0,5% de las filas) | `LEFT JOIN` + categoría "Sin categoría (MCG 35)" |
| `is_xb` no coincide con país emisor vs. comercio | Descartar y recalcular con `ctry_card <> ctry_mrch` |

Dos decisiones que me parece importante defender:

1. **Los negativos no se borran en staging.** Se marcan con `es_compra_valida` y se excluyen al calcular negocio. Así puedo medir cuánto cambia el resultado si se tratan como devoluciones: el costo del cashback queda en USD 178.470,91 en vez de USD 178.608,19 (0,08% de diferencia).
2. **`is_xb` no se usa.** Con los países homologados, 1.296.187 compras internacionales venían marcadas como locales y 144.264 al revés. El flag se recalcula desde los países; usarlo habría dejado el costo del cashback en USD 135.320,10, unos USD 43.288 por debajo del valor real.

## Dashboard

Dos páginas en Power BI, lienzo 1280×720, con paleta `#1A56DB` / `#FBBF24` / `#7C3AED`.

**Página 1 · Executive Overview** — los cinco KPIs, evolución trimestral de gasto y ticket, ticket por producto y concentración por categoría.

![Página 1](assets/pagina1_executive_overview.png)

**Página 2 · Campaña Cashback · Mayo 2024** — costo y cobertura de la campaña, reparto entre tarjetas topadas y proporcionales, países destino, categorías y el antes/después del tope.

![Página 2](assets/pagina2_campana_cashback.png)

Archivo: [`dashboard/Masterplop_Dashboard.pbix`](dashboard/Masterplop_Dashboard.pbix). El tema está en [`dashboard/Masterplop_Theme.json`](dashboard/Masterplop_Theme.json).

> El `.pbix` lee los parquet de `data/model/` por ruta local. Esos archivos no se versionan (pesan ~95 MB), así que para abrirlo hay que generarlos primero con los scripts y, si cambia la ruta, actualizar el origen en Power Query.

## Cómo reproducirlo

Requisitos: DuckDB CLI y los archivos originales en `data/raw/` (`db_transac.csv` y `mcg_list.xlsx`). Desde la raíz del proyecto:

```powershell
duckdb data\masterplop.duckdb
```

```sql
.read sql/02_limpieza_staging.sql
.read sql/03_modelo_estrella.sql
.read sql/04_kpis_negocio.sql
.read sql/05_cashback_campana.sql
```

Los KPIs y el cashback se imprimen en consola. Para regenerar los parquet que consume Power BI, el script `05` termina con los `COPY ... TO 'data/model/...'`.

## Estructura

```text
masterplop-analytics-artefact/
├── assets/                       # Logo y capturas del dashboard
├── dashboard/                    # .pbix y tema
├── data/
│   ├── raw/                      # CSV y catálogo originales (ignorados)
│   └── model/                    # Parquet del modelo (ignorados)
├── docs/
│   ├── AI_LOG.md                 # Registro de uso de IA
│   └── hallazgos_calidad.md      # 7 hallazgos y decisiones
├── sql/                          # 01 a 05
└── README.md
```

## Sobre el uso de IA

Usé IA como apoyo para escribir y revisar SQL, ordenar los hallazgos y armar la especificación del dashboard. Cada cifra la verifiqué contra consultas propias en DuckDB antes de pasarla al informe. El detalle de qué pedí, qué me devolvió y qué comprobé está en [`docs/AI_LOG.md`](docs/AI_LOG.md).

---

**Juan Sebastián Sandoval** · [@Sebas0317](https://github.com/Sebas0317)
