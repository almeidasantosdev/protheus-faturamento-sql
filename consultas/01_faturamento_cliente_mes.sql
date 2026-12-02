-- =============================================================================
-- Pergunta: Quanto os 10 maiores clientes faturaram em cada mês de 2025?
--           (relatório em formato de planilha: clientes nas linhas, meses nas colunas)
-- Regras de faturamento usadas em todos os relatórios:
--   * só registros ativos:            D_E_L_E_T_ = ' ' em todas as tabelas
--   * só notas normais:                D2_TIPO = 'N'
--   * só TES que gera duplicata:       F4_DUPLIC = 'S' (exclui bonificação/remessa)
--   * tabelas compartilhadas:          A1_FILIAL / F4_FILIAL = '  ' (em branco)
-- Técnicas: JOINs com as chaves do Protheus, CTE, agregação condicional (pivot),
--           ROW_NUMBER para o Top 10.
-- =============================================================================
WITH FATURAMENTO AS (
    SELECT SD2.D2_CLIENTE,
           SD2.D2_LOJA,
           SUBSTRING(SD2.D2_EMISSAO, 5, 2) AS MES,
           SD2.D2_TOTAL
    FROM SD2010 SD2
    INNER JOIN SF4010 SF4
            ON SF4.F4_FILIAL  = '  '
           AND SF4.F4_CODIGO  = SD2.D2_TES
           AND SF4.D_E_L_E_T_ = ' '
    WHERE SD2.D_E_L_E_T_ = ' '
      AND SD2.D2_TIPO    = 'N'
      AND SF4.F4_DUPLIC  = 'S'
      AND SD2.D2_EMISSAO BETWEEN '20250101' AND '20251231'
),
POR_CLIENTE AS (
    SELECT D2_CLIENTE, D2_LOJA,
           SUM(CASE WHEN MES = '01' THEN D2_TOTAL ELSE 0 END) AS JAN,
           SUM(CASE WHEN MES = '02' THEN D2_TOTAL ELSE 0 END) AS FEV,
           SUM(CASE WHEN MES = '03' THEN D2_TOTAL ELSE 0 END) AS MAR,
           SUM(CASE WHEN MES = '04' THEN D2_TOTAL ELSE 0 END) AS ABR,
           SUM(CASE WHEN MES = '05' THEN D2_TOTAL ELSE 0 END) AS MAI,
           SUM(CASE WHEN MES = '06' THEN D2_TOTAL ELSE 0 END) AS JUN,
           SUM(CASE WHEN MES = '07' THEN D2_TOTAL ELSE 0 END) AS JUL,
           SUM(CASE WHEN MES = '08' THEN D2_TOTAL ELSE 0 END) AS AGO,
           SUM(CASE WHEN MES = '09' THEN D2_TOTAL ELSE 0 END) AS SETEMBRO,
           SUM(CASE WHEN MES = '10' THEN D2_TOTAL ELSE 0 END) AS OUT_,
           SUM(CASE WHEN MES = '11' THEN D2_TOTAL ELSE 0 END) AS NOV,
           SUM(CASE WHEN MES = '12' THEN D2_TOTAL ELSE 0 END) AS DEZ,
           SUM(D2_TOTAL) AS TOTAL_ANO,
           ROW_NUMBER() OVER (ORDER BY SUM(D2_TOTAL) DESC) AS POSICAO
    FROM FATURAMENTO
    GROUP BY D2_CLIENTE, D2_LOJA
)
SELECT PC.POSICAO,
       PC.D2_CLIENTE AS CODIGO,
       PC.D2_LOJA    AS LOJA,
       RTRIM(SA1.A1_NOME) AS CLIENTE,
       SA1.A1_EST    AS UF,
       ROUND(PC.JAN, 2) AS JAN, ROUND(PC.FEV, 2) AS FEV, ROUND(PC.MAR, 2) AS MAR,
       ROUND(PC.ABR, 2) AS ABR, ROUND(PC.MAI, 2) AS MAI, ROUND(PC.JUN, 2) AS JUN,
       ROUND(PC.JUL, 2) AS JUL, ROUND(PC.AGO, 2) AS AGO, ROUND(PC.SETEMBRO, 2) AS [SET],
       ROUND(PC.OUT_, 2) AS [OUT], ROUND(PC.NOV, 2) AS NOV, ROUND(PC.DEZ, 2) AS DEZ,
       ROUND(PC.TOTAL_ANO, 2) AS TOTAL_ANO
FROM POR_CLIENTE PC
INNER JOIN SA1010 SA1
        ON SA1.A1_FILIAL  = '  '
       AND SA1.A1_COD     = PC.D2_CLIENTE
       AND SA1.A1_LOJA    = PC.D2_LOJA
       AND SA1.D_E_L_E_T_ = ' '
WHERE PC.POSICAO <= 10
ORDER BY PC.POSICAO;
