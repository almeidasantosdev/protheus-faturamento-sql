-- =============================================================================
-- Pergunta (suporte/sustentação): existem notas com problema de integridade?
--   1) itens ativos (SD2) de uma nota cujo cabeçalho (SF2) está excluído
--   2) cabeçalho ativo cujo F2_VALMERC difere da soma dos itens (D2_TOTAL)
--   3) cabeçalho ativo sem nenhum item ativo
-- A base fictícia tem algumas dessas situações inseridas de propósito pelo gerador.
-- Técnicas: EXISTS / NOT EXISTS, subconsulta agregada, UNION ALL, ABS.
-- =============================================================================
SELECT 'ITENS ATIVOS COM CABECALHO EXCLUIDO' AS OCORRENCIA,
       SF2.F2_FILIAL AS FILIAL, SF2.F2_DOC AS DOCUMENTO, SF2.F2_SERIE AS SERIE,
       SF2.F2_EMISSAO AS EMISSAO, SF2.F2_VALMERC AS VALOR_CABECALHO,
       (SELECT ROUND(SUM(SD2.D2_TOTAL), 2) FROM SD2010 SD2
         WHERE SD2.D2_FILIAL = SF2.F2_FILIAL AND SD2.D2_DOC = SF2.F2_DOC
           AND SD2.D2_SERIE = SF2.F2_SERIE AND SD2.D_E_L_E_T_ = ' ') AS VALOR_ITENS
FROM SF2010 SF2
WHERE SF2.D_E_L_E_T_ = '*'
  AND EXISTS (SELECT 1 FROM SD2010 SD2
               WHERE SD2.D2_FILIAL = SF2.F2_FILIAL AND SD2.D2_DOC = SF2.F2_DOC
                 AND SD2.D2_SERIE = SF2.F2_SERIE AND SD2.D2_CLIENTE = SF2.F2_CLIENTE
                 AND SD2.D2_LOJA = SF2.F2_LOJA AND SD2.D_E_L_E_T_ = ' ')

UNION ALL

SELECT 'VALOR CABECALHO DIFERENTE DOS ITENS',
       SF2.F2_FILIAL, SF2.F2_DOC, SF2.F2_SERIE, SF2.F2_EMISSAO, SF2.F2_VALMERC,
       ROUND(ITENS.TOTAL, 2)
FROM SF2010 SF2
INNER JOIN (SELECT D2_FILIAL, D2_DOC, D2_SERIE, D2_CLIENTE, D2_LOJA, SUM(D2_TOTAL) AS TOTAL
              FROM SD2010
             WHERE D_E_L_E_T_ = ' '
             GROUP BY D2_FILIAL, D2_DOC, D2_SERIE, D2_CLIENTE, D2_LOJA) ITENS
        ON ITENS.D2_FILIAL = SF2.F2_FILIAL AND ITENS.D2_DOC = SF2.F2_DOC
       AND ITENS.D2_SERIE = SF2.F2_SERIE AND ITENS.D2_CLIENTE = SF2.F2_CLIENTE
       AND ITENS.D2_LOJA = SF2.F2_LOJA
WHERE SF2.D_E_L_E_T_ = ' '
  AND ABS(SF2.F2_VALMERC - ITENS.TOTAL) > 0.01

UNION ALL

SELECT 'CABECALHO ATIVO SEM ITENS',
       SF2.F2_FILIAL, SF2.F2_DOC, SF2.F2_SERIE, SF2.F2_EMISSAO, SF2.F2_VALMERC, NULL
FROM SF2010 SF2
WHERE SF2.D_E_L_E_T_ = ' '
  AND NOT EXISTS (SELECT 1 FROM SD2010 SD2
                   WHERE SD2.D2_FILIAL = SF2.F2_FILIAL AND SD2.D2_DOC = SF2.F2_DOC
                     AND SD2.D2_SERIE = SF2.F2_SERIE AND SD2.D_E_L_E_T_ = ' ')
ORDER BY 1, 2, 3;
