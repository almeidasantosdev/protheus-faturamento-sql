-- =============================================================================
-- Pergunta: Como evolui o faturamento mensal de cada filial, comparado ao mês
--           anterior (MoM) e ao mesmo mês do ano anterior (YoY)?
-- Técnicas: CTE, LAG com PARTITION BY filial, conversão da data AAAAMMDD.
-- =============================================================================
WITH MENSAL AS (
    SELECT SD2.D2_FILIAL                    AS FILIAL,
           LEFT(SD2.D2_EMISSAO, 6)          AS ANO_MES,
           COUNT(DISTINCT SD2.D2_DOC)       AS QTD_NOTAS,
           SUM(SD2.D2_TOTAL)                AS FATURAMENTO
    FROM SD2010 SD2
    INNER JOIN SF4010 SF4
            ON SF4.F4_FILIAL  = '  '
           AND SF4.F4_CODIGO  = SD2.D2_TES
           AND SF4.D_E_L_E_T_ = ' '
    WHERE SD2.D_E_L_E_T_ = ' '
      AND SD2.D2_TIPO    = 'N'
      AND SF4.F4_DUPLIC  = 'S'
    GROUP BY SD2.D2_FILIAL, LEFT(SD2.D2_EMISSAO, 6)
)
SELECT FILIAL,
       ANO_MES,
       QTD_NOTAS,
       ROUND(FATURAMENTO, 2) AS FATURAMENTO,
       ROUND(FATURAMENTO / QTD_NOTAS, 2) AS TICKET_MEDIO_NF,
       ROUND(100.0 * (FATURAMENTO / LAG(FATURAMENTO, 1) OVER (PARTITION BY FILIAL ORDER BY ANO_MES) - 1), 1)
           AS VARIACAO_MOM_PCT,
       ROUND(100.0 * (FATURAMENTO / LAG(FATURAMENTO, 12) OVER (PARTITION BY FILIAL ORDER BY ANO_MES) - 1), 1)
           AS VARIACAO_YOY_PCT
FROM MENSAL
ORDER BY FILIAL, ANO_MES;
