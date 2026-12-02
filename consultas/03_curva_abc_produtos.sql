-- =============================================================================
-- Pergunta: Quais produtos concentram o faturamento de 2025? Curva ABC
--           (A = até 80% do acumulado, B = até 95%, C = restante).
-- Técnicas: JOIN com SB1 e SBM (grupo), CTE, RANK, SUM() OVER () para % e
--           % acumulado, CASE para a classe.
-- =============================================================================
WITH POR_PRODUTO AS (
    SELECT SD2.D2_COD,
           SUM(SD2.D2_QUANT) AS QUANTIDADE,
           SUM(SD2.D2_TOTAL) AS FATURAMENTO
    FROM SD2010 SD2
    INNER JOIN SF4010 SF4
            ON SF4.F4_FILIAL  = '  '
           AND SF4.F4_CODIGO  = SD2.D2_TES
           AND SF4.D_E_L_E_T_ = ' '
    WHERE SD2.D_E_L_E_T_ = ' '
      AND SD2.D2_TIPO    = 'N'
      AND SF4.F4_DUPLIC  = 'S'
      AND SD2.D2_EMISSAO BETWEEN '20250101' AND '20251231'
    GROUP BY SD2.D2_COD
),
ACUMULADO AS (
    SELECT D2_COD, QUANTIDADE, FATURAMENTO,
           RANK() OVER (ORDER BY FATURAMENTO DESC) AS POSICAO,
           100.0 * FATURAMENTO / SUM(FATURAMENTO) OVER () AS PART_PCT,
           100.0 * SUM(FATURAMENTO) OVER (ORDER BY FATURAMENTO DESC ROWS UNBOUNDED PRECEDING)
                 / SUM(FATURAMENTO) OVER () AS ACUM_PCT
    FROM POR_PRODUTO
)
SELECT AC.POSICAO,
       RTRIM(AC.D2_COD)    AS PRODUTO,
       RTRIM(SB1.B1_DESC)  AS DESCRICAO,
       RTRIM(SBM.BM_DESC)  AS GRUPO,
       AC.QUANTIDADE,
       ROUND(AC.FATURAMENTO, 2) AS FATURAMENTO,
       ROUND(AC.PART_PCT, 2)    AS PARTICIPACAO_PCT,
       ROUND(AC.ACUM_PCT, 2)    AS ACUMULADO_PCT,
       CASE WHEN AC.ACUM_PCT - AC.PART_PCT < 80 THEN 'A'
            WHEN AC.ACUM_PCT - AC.PART_PCT < 95 THEN 'B'
            ELSE 'C' END        AS CLASSE_ABC
FROM ACUMULADO AC
INNER JOIN SB1010 SB1
        ON SB1.B1_FILIAL  = '  '
       AND SB1.B1_COD     = AC.D2_COD
       AND SB1.D_E_L_E_T_ = ' '
LEFT JOIN SBM010 SBM
       ON SBM.BM_FILIAL  = '  '
      AND SBM.BM_GRUPO   = SB1.B1_GRUPO
      AND SBM.D_E_L_E_T_ = ' '
ORDER BY AC.POSICAO;
