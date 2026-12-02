-- =============================================================================
-- Pergunta: Quais clientes ativos (não bloqueados) estão há mais de 90 dias sem
--           comprar? Lista para a equipe comercial reativar.
-- A data de referência é a última emissão da base, para o resultado não mudar
-- conforme o dia em que a consulta roda (em produção, use GETDATE()).
-- Técnicas: CTE, MAX, CONVERT de AAAAMMDD para DATE (estilo 112), DATEDIFF,
--           LEFT JOIN com agregação.
-- =============================================================================
WITH REFERENCIA AS (
    SELECT CONVERT(DATE, MAX(F2_EMISSAO), 112) AS DATA_REF
    FROM SF2010
    WHERE D_E_L_E_T_ = ' '
),
ULTIMA_COMPRA AS (
    SELECT F2_CLIENTE, F2_LOJA,
           MAX(F2_EMISSAO) AS ULTIMA_EMISSAO,
           COUNT(*)        AS QTD_NOTAS,
           SUM(F2_VALBRUT) AS VALOR_TOTAL
    FROM SF2010
    WHERE D_E_L_E_T_ = ' ' AND F2_TIPO = 'N'
    GROUP BY F2_CLIENTE, F2_LOJA
)
SELECT SA1.A1_COD AS CODIGO,
       SA1.A1_LOJA AS LOJA,
       RTRIM(SA1.A1_NOME) AS CLIENTE,
       RTRIM(SA1.A1_MUN) AS MUNICIPIO,
       SA1.A1_EST AS UF,
       CONVERT(DATE, UC.ULTIMA_EMISSAO, 112) AS ULTIMA_COMPRA,
       DATEDIFF(DAY, CONVERT(DATE, UC.ULTIMA_EMISSAO, 112), REF.DATA_REF) AS DIAS_SEM_COMPRA,
       UC.QTD_NOTAS,
       ROUND(UC.VALOR_TOTAL, 2) AS VALOR_HISTORICO
FROM SA1010 SA1
CROSS JOIN REFERENCIA REF
LEFT JOIN ULTIMA_COMPRA UC
       ON UC.F2_CLIENTE = SA1.A1_COD
      AND UC.F2_LOJA    = SA1.A1_LOJA
WHERE SA1.A1_FILIAL  = '  '
  AND SA1.D_E_L_E_T_ = ' '
  AND SA1.A1_MSBLQL <> '1'
  AND (UC.ULTIMA_EMISSAO IS NULL
       OR DATEDIFF(DAY, CONVERT(DATE, UC.ULTIMA_EMISSAO, 112), REF.DATA_REF) > 90)
ORDER BY VALOR_HISTORICO DESC;
