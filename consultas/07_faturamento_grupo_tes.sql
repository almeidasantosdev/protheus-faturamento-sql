-- =============================================================================
-- Pergunta: Quanto cada grupo de produtos faturou em 2025 e quanto saiu sem
--           faturar (bonificação), separando vendas dentro e fora do estado
--           pelo CFOP (5xxx = dentro da UF, 6xxx = fora da UF)?
-- Técnicas: JOIN SD2 x SB1 x SBM x SF4, agregação condicional por F4_DUPLIC e
--           por CFOP, participação com SUM() OVER ().
-- =============================================================================
SELECT RTRIM(SBM.BM_DESC) AS GRUPO,
       ROUND(SUM(CASE WHEN SF4.F4_DUPLIC = 'S' THEN SD2.D2_TOTAL ELSE 0 END), 2) AS FATURADO,
       ROUND(SUM(CASE WHEN SF4.F4_DUPLIC = 'S' AND LEFT(SD2.D2_CF, 1) = '5'
                      THEN SD2.D2_TOTAL ELSE 0 END), 2)                       AS FATURADO_DENTRO_UF,
       ROUND(SUM(CASE WHEN SF4.F4_DUPLIC = 'S' AND LEFT(SD2.D2_CF, 1) = '6'
                      THEN SD2.D2_TOTAL ELSE 0 END), 2)                       AS FATURADO_FORA_UF,
       ROUND(SUM(CASE WHEN SF4.F4_DUPLIC = 'N' THEN SD2.D2_TOTAL ELSE 0 END), 2) AS BONIFICADO,
       ROUND(100.0 * SUM(CASE WHEN SF4.F4_DUPLIC = 'S' THEN SD2.D2_TOTAL ELSE 0 END)
             / SUM(SUM(CASE WHEN SF4.F4_DUPLIC = 'S' THEN SD2.D2_TOTAL ELSE 0 END)) OVER (), 1)
                                                                              AS PARTICIPACAO_PCT
FROM SD2010 SD2
INNER JOIN SF4010 SF4
        ON SF4.F4_FILIAL = '  ' AND SF4.F4_CODIGO = SD2.D2_TES AND SF4.D_E_L_E_T_ = ' '
INNER JOIN SB1010 SB1
        ON SB1.B1_FILIAL = '  ' AND SB1.B1_COD = SD2.D2_COD AND SB1.D_E_L_E_T_ = ' '
INNER JOIN SBM010 SBM
        ON SBM.BM_FILIAL = '  ' AND SBM.BM_GRUPO = SB1.B1_GRUPO AND SBM.D_E_L_E_T_ = ' '
WHERE SD2.D_E_L_E_T_ = ' '
  AND SD2.D2_TIPO    = 'N'
  AND SD2.D2_EMISSAO BETWEEN '20250101' AND '20251231'
GROUP BY SBM.BM_DESC
ORDER BY FATURADO DESC;
