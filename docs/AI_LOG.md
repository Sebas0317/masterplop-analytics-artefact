# AI Log

Registro del uso de IA en este proyecto. No lo pongo para mostrar que usé IA, sino para dejar claro qué me dio, qué verifiqué por mi cuenta y qué decidí al final. Todas las cifras que aparecen acá las contrasté contra DuckDB antes de darlas por buenas.

---

## Entrada 1 — El CLI de DuckDB no arrancaba

**Prompt:**
> `.\duckdb.exe data\masterplop.duckdb` me da "The term is not recognized".

**Qué me devolvió la IA:**
Que el problema no era la base ni el comando, sino que el binario `duckdb.exe` no existía en la carpeta. También detectó que el `.duckdb` estaba bloqueado por DBeaver y que estaba vacío (12 KB, sin tablas).

**Qué verifiqué:**
- Listé la carpeta y confirmé que no había `duckdb.exe`.
- Confirmé que `data/masterplop.duckdb` era el archivo de datos, no el programa.
- Verifiqué el bloqueo con el mensaje de DuckDB de Python (PID de DBeaver).

**Decisión:** instalar el CLI de DuckDB y ejecutar los scripts desde la raíz del proyecto, no desde `sql/`.

---

## Entrada 2 — Armar los hallazgos de calidad

**Prompt:**
> Te pasé las consultas SQL de la auditoría y te pedí ayuda para construir los hallazgos de calidad en base a esos resultados.

**Qué me devolvió la IA:**
Un borrador de hallazgos ordenado por problema: nulos y duplicados, variantes de `product_type`, alias de países, formatos de fecha y hora, montos negativos, `mcg_id` 35 fuera del catálogo y la inconsistencia de `is_xb`. Para cada uno propuso la evidencia (la consulta y su cifra) y una decisión de limpieza.

**Qué verifiqué:**
- Corroboré cada cifra contra el resultado de las consultas que ya había corrido.
- Revisé que cada hallazgo tuviera su consulta de respaldo y no quedara como una afirmación suelta.
- Ajusté las decisiones: dejar los negativos en staging y filtrarlos en la capa de negocio, y usar `LEFT JOIN` para no perder el MCG 35.

**Decisión:** el resultado quedó en `docs/hallazgos_calidad.md`, con 7 hallazgos y la decisión tomada en cada caso.

---

## Entrada 3 — Limpieza de comentarios en los SQL

**Prompt:**
> Limpia los comentarios de los SQL, lo más simple posible

**Qué me devolvió la IA:**
Versiones con comentarios cortos (`-- control`, `-- salida a parquet`, `-- top países destino`) y sin párrafos explicativos largos.

**Qué verifiqué:**
- `git diff` en los archivos versionados para confirmar que solo cambiaran líneas de comentario.
- Comparé que ninguna consulta, nombre de columna ni ruta se hubiera tocado.
- Revisé que los archivos nuevos tuvieran el mismo SQL que ya estaba validado.

**Decisión:** aceptar el cambio solo en comentarios; la lógica quedó intacta.

---

## Entrada 4 — Revisión contra los entregables del PDF

**Prompt:**
> ¿Vamos acorde a estos entregables? (código SQL, justificación de negocio, dashboard, AI Log)

**Qué me devolvió la IA:**
Una lista de brechas: el SQL estaba, pero faltaban el README, el dashboard, el tema de colores, los parquet del modelo y el AI Log. También señaló que el `.duckdb` seguía bloqueado por DBeaver.

**Qué verifiqué:**
- `git ls-files` para ver qué estaba versionado.
- Listado de `dashboard/` para confirmar que estaba vacío.
- Listado de `data/model/` para confirmar que solo existían los parquet de staging.
- Lectura del PDF de instrucciones para contrastar los requisitos reales.

**Decisión:** priorizar README, tema del dashboard y exportación de las tablas del modelo antes de armar el `.pbix`.

---

## Entrada 5 — La regla de uso de IA

**Prompt:**
> ¿Estamos al día con la parte de IA del desafío?

**Qué me devolvió la IA:**
Que usar IA está permitido y que la condición real es poder explicar cada línea. También que el AI Log es un bonus, no un requisito.

**Qué verifiqué:**
- Releí la sección del PDF sobre IA para confirmar que no prohíbe su uso.
- Revisé si existía un AI Log en el repo: no existía.

**Decisión:** escribir este log con interacciones reales y preparar la defensa técnica de cada script.

---

## Entrada 6 — Del SQL a Power BI

**Prompt:**
> Ya tengo los parquet del modelo estrella, ¿cómo los conecto en Power BI y qué relaciones armo?

**Qué me devolvió la IA:**
La ruta de carga (Obtener datos → Parquet), la lista de relaciones 1 a muchos (`dim_card`, `dim_date`, `dim_mcg` contra el hecho y `dim_card` contra la tabla de campaña) y la recomendación de marcar `dim_date` como tabla de fechas y ocultar las claves técnicas.

**Qué verifiqué:**
- Abrí la vista Modelo y comprobé que no hubiera relaciones muchos a muchos ni direcciones de filtro raras.
- Confirmé que `fact_transacciones` tuviera las tres claves foráneas antes de relacionar.
- Comparé el conteo de filas de cada parquet con el resultado de la consulta (`2.400.000`, `59.997`, `182`, `26`).

**Decisión:** modelo en estrella simple, sin tabla de países aparte: el país emisor vive en `dim_card` y el país del comercio en el hecho.

---

## Entrada 7 — La tarjeta de transacciones mostraba 28.885

**Prompt:**
> En la página 1 la tarjeta de transacciones dice 28,89 mil, ¿está bien?

**Qué me devolvió la IA:**
Que no: ese número era la suma de la columna `transacciones` de la tabla de campaña (las transacciones elegibles de mayo), no el total del negocio. Me propuso crear una medida `Transacciones` sobre el hecho con `es_compra_valida = 1`.

**Qué verifiqué:**
- Sumé la columna a mano en DuckDB: 28.885, efectivamente las transacciones de la campaña.
- Conté las transacciones válidas del hecho: 2.397.600.
- Reemplacé el campo en la tarjeta y comprobé que el visual mostrara 2,40 mill.

**Decisión:** en el dashboard, las tarjetas del negocio leen siempre del hecho y las de campaña de la tabla de campaña. No mezclar orígenes en un mismo visual.

---

## Entrada 8 — Todas las barras de países daban el mismo valor

**Prompt:**
> En el gráfico de países todas las barras salen en USD 7.327.232, aunque el eje tiene `ctry_mrch` y la medida filtra por país.

**Qué me devolvió la IA:**
Que el problema era el contexto de filtro: dentro de `CALCULATE`, un filtro sobre la misma columna que usa el eje (`fact_transacciones[ctry_mrch] <> "Chile"`) reemplaza el filtro del visual en vez de combinarse. La solución era envolver esa condición en `KEEPFILTERS`.

**Qué verifiqué:**
- Reproduje el comportamiento: con el filtro directo, cada categoría recibía el total.
- Cambié la medida a `KEEPFILTERS(fact_transacciones[ctry_mrch] <> "Chile")` y el gráfico se abrió por país.
- Comprobé que el total siguiera en USD 7.327.231,90 y que Brasil quedara primero.

**Decisión:** cuando filtro dentro de `CALCULATE` por la misma columna de un eje, uso `KEEPFILTERS`. Lo dejé anotado porque es un error que se repite.

---

## Entrada 9 — Borré la columna `en_tope`

**Prompt:**
> Eliminé `en_tope` de la tabla de campaña, ¿tengo que volver a correr todo el pipeline?

**Qué me devolvió la IA:**
Que no hacía falta: es una columna derivada y se puede reconstruir con `IF(gasto_elegible * 0.07 >= 50, 1, 0)`, o reemplazar sus usos por `cashback_final >= 50`.

**Qué verifiqué:**
- Recalculé las tarjetas en tope con la nueva condición: 2.681, igual que antes.
- Revisé que `[Tarjetas en tope]` y la columna del donut devolvieran los mismos porcentajes.

**Decisión:** recrear la columna en el modelo (no en el parquet) para no tocar el pipeline por un campo que se deriva de otros dos.

---

## Entrada 10 — Cierre de cifras y formato

**Prompt:**
> Revisa las capturas contra los números del SQL antes de cerrar.

**Qué me devolvió la IA:**
Una lista de diferencias de formato más que de datos: unidades "mil" activadas en tarjetas que debían mostrar el entero, separador de miles faltante, etiquetas de la línea superpuestas y un gráfico Top 8 con scrollbar por falta de espacio.

**Qué verifiqué:**
- Comparé una por una las cifras del dashboard con la salida de `04_kpis_negocio.sql` y `05_cashback_campana.sql`.
- Dejé el formato regional en español para que el separador decimal y de miles fuera consistente en toda la página.
- Confirmé que el total de gasto elegible de la campaña coincidiera por las dos vías (hecho y tabla de campaña): USD 7.327.231,90.

**Decisión:** el dashboard no inventa métricas: cada visual sale de una medida que ya existe en SQL. Si un número no cuadra, se revisa la medida, no se ajusta el visual.

---

**Regla que seguí todo el proyecto:** la IA propone, yo corro la consulta. Ninguna cifra entró al README ni al dashboard sin pasar por DuckDB primero.
