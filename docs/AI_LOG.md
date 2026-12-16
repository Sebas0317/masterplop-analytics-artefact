# AI Log

Registro del uso de IA en este proyecto. La idea no es mostrar que use IA, sino que me dio y que verifique por mi cuenta.

> Nota: este archivo se armo a partir de interacciones reales de la sesion de trabajo. Revisar y ajustar cada entrada antes de entregar. Si una entrada no refleja lo que realmente paso, se borra.

---

## Entrada 1 — El CLI de DuckDB no arrancaba

**Prompt:**
> `.\duckdb.exe data\masterplop.duckdb` me da "The term is not recognized".

**Que me devolvio la IA:**
Que el problema no era la base ni el comando, sino que el binario `duckdb.exe` no existia en la carpeta. Tambien detecto que el `.duckdb` estaba bloqueado por DBeaver y que estaba vacio (12 KB, sin tablas).

**Que verifique:**
- Liste la carpeta y confirme que no habia `duckdb.exe`.
- Confirme que `data/masterplop.duckdb` era el archivo de datos, no el programa.
- Verifique el bloqueo con el mensaje de DuckDB de Python (PID de DBeaver).

**Decision:** instalar el CLI de DuckDB y ejecutar los scripts desde la raiz del proyecto, no desde `sql/`.

---

## Entrada 2 — Armar los hallazgos de calidad

**Prompt:**
> Te pase las consultas SQL de la auditoria y te pedi ayuda para construir los hallazgos de calidad en base a esos resultados.

**Que me devolvio la IA:**
Un borrador de hallazgos ordenado por problema: nulos y duplicados, variantes de `product_type`, alias de paises, formatos de fecha y hora, montos negativos, `mcg_id` 35 fuera del catalogo y la inconsistencia de `is_xb`. Para cada uno propuso la evidencia (la consulta y su cifra) y una decision de limpieza.

**Que verifique:**
- Corrobore cada cifra contra el resultado de las consultas que ya habia corrido.
- Revise que cada hallazgo tuviera su consulta de respaldo y no quedara como una afirmacion suelta.
- Ajuste las decisiones: dejar los negativos en staging y filtrarlos en la capa de negocio, y usar `LEFT JOIN` para no perder el MCG 35.

**Decision:** el resultado quedo en `docs/hallazgos_calidad.md`, con 7 hallazgos y la decision tomada en cada caso.

---

## Entrada 3 — Limpieza de comentarios en los SQL

**Prompt:**
> Limpia los comentarios de los SQL, lo mas simple posible

**Que me devolvio la IA:**
Versiones con comentarios cortos (`-- control`, `-- salida a parquet`, `-- top paises destino`) y sin parrafos explicativos largos.

**Que verifique:**
- `git diff` en los archivos versionados para confirmar que solo cambiaran lineas de comentario.
- Compare que ninguna consulta, nombre de columna ni ruta se hubiera tocado.
- Revise que los archivos nuevos tuvieran el mismo SQL que ya estaba validado.

**Decision:** aceptar el cambio solo en comentarios; la logica quedo intacta.

---

## Entrada 4 — Revision contra los entregables del PDF

**Prompt:**
> ¿Vamos acorde a estos entregables? (codigo SQL, justificacion de negocio, dashboard, AI Log)

**Que me devolvio la IA:**
Una lista de brechas: el SQL estaba, pero faltaban el README, el dashboard, el tema de colores, los parquet del modelo y el AI Log. Tambien señalo que el `.duckdb` seguia bloqueado por DBeaver.

**Que verifique:**
- `git ls-files` para ver que estaba versionado.
- Listado de `dashboard/` para confirmar que estaba vacio.
- Listado de `data/model/` para confirmar que solo existian los parquet de staging.
- Lectura del PDF de instrucciones para contrastar los requisitos reales.

**Decision:** priorizar README, tema del dashboard y exportacion de las tablas del modelo antes de armar el `.pbix`.

---

## Entrada 5 — La regla de uso de IA

**Prompt:**
> ¿Estamos al dia con la parte de IA del desafio?

**Que me devolvio la IA:**
Que usar IA esta permitido y que la condicion real es poder explicar cada linea. Tambien que el AI Log es un bonus, no un requisito.

**Que verifique:**
- Relei la seccion del PDF sobre IA para confirmar que no prohibe su uso.
- Revise si existia un AI Log en el repo: no existia.

**Decision:** escribir este log con interacciones reales y preparar la defensa tecnica de cada script.

---
