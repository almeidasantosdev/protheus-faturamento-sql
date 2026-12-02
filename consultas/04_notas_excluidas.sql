-- =============================================================================
-- Pergunta: Quantas notas de saída foram excluídas (canceladas) por mês e qual
--           o valor que deixou de ser faturado?
-- No Protheus, ao excluir um documento de saída o registro não é apagado do
-- banco: SF2 e SD2 recebem D_E_L_E_T_ = '*'. Por isso todo relatório precisa
-- filtrar D_E_L_E_T_ = ' ', e esta consulta faz o contrário para auditar.
-- Em um ambiente real, confira também os livros fiscais (SF3, campo F3_DTCANC)
-- e o status na SEFAZ: esta base fictícia não tem essas tabelas.
-- Técnicas: agregação condicional, COUNT com CASE, % sobre o total.
-- =============================================================================
SELECT LEFT(SF2.F2_EMISSAO, 6)                                         AS ANO_MES,
       COUNT(*)                                                        AS NOTAS_EMITIDAS,
       SUM(CASE WHEN SF2.D_E_L_E_T_ = '*' THEN 1 ELSE 0 END)           AS NOTAS_EXCLUIDAS,
       ROUND(100.0 * SUM(CASE WHEN SF2.D_E_L_E_T_ = '*' THEN 1 ELSE 0 END) / COUNT(*), 1)
                                                                       AS EXCLUIDAS_PCT,
       ROUND(SUM(CASE WHEN SF2.D_E_L_E_T_ = '*' THEN SF2.F2_VALBRUT ELSE 0 END), 2)
                                                                       AS VALOR_EXCLUIDO
FROM SF2010 SF2
WHERE SF2.F2_TIPO = 'N'
GROUP BY LEFT(SF2.F2_EMISSAO, 6)
ORDER BY ANO_MES;
