-- Databricks notebook source
-- 05_gold_desafio | Lakehouse Sismico | Aula 3
-- Celula 1: Gold por magnitude
CREATE OR REPLACE TABLE sismos.gold.terremotos_por_magnitude
COMMENT 'Quantidade e percentual de terremotos por grau inteiro de magnitude e por fonte. O percentual e calculado dentro de cada fonte. Nao some as fontes. Origem: sismos.silver.eventos, tipo = earthquake.'
AS
WITH magnitude_por_grau AS (
    SELECT FLOOR(magnitude) AS grau, fonte, COUNT(*) AS terremotos
    FROM sismos.silver.eventos
    WHERE tipo = 'earthquake'
    GROUP BY grau, fonte
)
SELECT grau, fonte, terremotos,
    ROUND(100.0 * terremotos / SUM(terremotos) OVER (PARTITION BY fonte), 2) AS percentual
FROM magnitude_por_grau
ORDER BY grau, fonte;

-- COMMAND ----------

-- Celula 2: Validacao dos percentuais
SELECT fonte, COUNT(*) AS total_linhas,
    COUNT(DISTINCT grau) AS graus_distintos,
    SUM(terremotos) AS total_terremotos,
    ROUND(SUM(percentual), 2) AS percentual_total
FROM sismos.gold.terremotos_por_magnitude
GROUP BY fonte
ORDER BY fonte;

-- COMMAND ----------

-- Celula 3: Prova 1 - Gutenberg-Richter
WITH comparacao AS (
    SELECT grau,
        SUM(terremotos) FILTER (WHERE fonte = 'usgs') AS usgs,
        SUM(terremotos) FILTER (WHERE fonte = 'emsc') AS emsc
    FROM sismos.gold.terremotos_por_magnitude
    GROUP BY grau
)
SELECT grau, usgs, emsc,
    ROUND(usgs / NULLIF(LEAD(usgs) OVER (ORDER BY grau), 0), 2) AS razao_usgs,
    ROUND(emsc / NULLIF(LEAD(emsc) OVER (ORDER BY grau), 0), 2) AS razao_emsc
FROM comparacao
ORDER BY grau;

-- COMMAND ----------

-- Celula 4: Gold por regiao
CREATE OR REPLACE TABLE sismos.gold.terremotos_por_regiao
COMMENT 'Terremotos por regiao e fonte, com total de eventos, quantidade de magnitude 5 ou mais, magnitude maxima e profundidade media em km. Regiao extraida do campo lugar por normalizacao textual especifica de cada fonte. Nao some as fontes. Origem: sismos.silver.eventos, tipo = earthquake.'
AS
WITH lugares_tratados AS (
    SELECT fonte, magnitude, profundidade_km,
        CASE
            WHEN fonte = 'usgs' THEN
                REGEXP_REPLACE(REGEXP_REPLACE(UPPER(TRIM(lugar)), '^[0-9]{4} +', ''), ' +EARTHQUAKE$', '')
            WHEN fonte = 'emsc' THEN UPPER(TRIM(lugar))
            ELSE UPPER(TRIM(lugar))
        END AS lugar_tratado
    FROM sismos.silver.eventos
    WHERE tipo = 'earthquake'
),
regioes AS (
    SELECT fonte, magnitude, profundidade_km,
        CASE
            WHEN fonte = 'usgs' THEN
                TRIM(REGEXP_REPLACE(REGEXP_REPLACE(
                    TRIM(ELEMENT_AT(SPLIT(lugar_tratado, ','), -1)),
                    '^[0-9]+([.][0-9]+)? KM [A-Z]+ OF +', ''), ' +REGION$', ''))
            WHEN fonte = 'emsc' THEN TRIM(ELEMENT_AT(SPLIT(lugar_tratado, ','), -1))
            ELSE lugar_tratado
        END AS regiao
    FROM lugares_tratados
)
SELECT COALESCE(NULLIF(regiao, ''), 'REGIAO DESCONHECIDA') AS regiao,
    fonte, COUNT(*) AS terremotos,
    COUNT_IF(magnitude >= 5) AS m5_ou_mais,
    MAX(magnitude) AS magnitude_max,
    ROUND(AVG(profundidade_km), 2) AS profundidade_media
FROM regioes
GROUP BY ALL
ORDER BY regiao, fonte;

-- COMMAND ----------

-- Celula 5: Prova 2 - Top 5 por fonte
WITH ranking AS (
    SELECT fonte, regiao, terremotos, m5_ou_mais, magnitude_max, profundidade_media,
        ROW_NUMBER() OVER (PARTITION BY fonte ORDER BY m5_ou_mais DESC, regiao) AS posicao
    FROM sismos.gold.terremotos_por_regiao
)
SELECT fonte, posicao, regiao, terremotos, m5_ou_mais, magnitude_max, profundidade_media
FROM ranking
WHERE posicao <= 5
ORDER BY fonte, posicao;

-- COMMAND ----------

-- Celula 6: Prova 3 - Conferencia das tres Gold
WITH silver AS (
    SELECT fonte, COUNT(*) AS na_silver
    FROM sismos.silver.eventos
    WHERE tipo = 'earthquake'
    GROUP BY fonte
),
gold_mes AS (
    SELECT fonte, SUM(terremotos) AS gold_por_mes
    FROM sismos.gold.terremotos_por_mes GROUP BY fonte
),
gold_magnitude AS (
    SELECT fonte, SUM(terremotos) AS gold_por_magnitude
    FROM sismos.gold.terremotos_por_magnitude GROUP BY fonte
),
gold_regiao AS (
    SELECT fonte, SUM(terremotos) AS gold_por_regiao
    FROM sismos.gold.terremotos_por_regiao GROUP BY fonte
)
SELECT s.fonte, s.na_silver, m.gold_por_mes, mg.gold_por_magnitude, r.gold_por_regiao,
    COALESCE(s.na_silver = m.gold_por_mes
        AND s.na_silver = mg.gold_por_magnitude
        AND s.na_silver = r.gold_por_regiao, FALSE) AS bate
FROM silver s
LEFT JOIN gold_mes m ON s.fonte = m.fonte
LEFT JOIN gold_magnitude mg ON s.fonte = mg.fonte
LEFT JOIN gold_regiao r ON s.fonte = r.fonte
ORDER BY s.fonte;