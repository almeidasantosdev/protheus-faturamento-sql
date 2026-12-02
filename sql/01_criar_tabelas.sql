-- =============================================================================
-- 01_criar_tabelas.sql (SQL Server / T-SQL)
-- Recria, num banco de estudo, a estrutura das tabelas do Protheus usadas nos
-- relatórios. Só os campos necessários foram incluídos (as tabelas reais têm
-- dezenas de campos a mais).
--
-- Convenções do Protheus reproduzidas aqui:
--   * Nome físico = alias + código da empresa + "0"  (SA1 da empresa 01 = SA1010)
--   * Campos caractere com tamanho fixo, preenchidos com espaços (default ' ')
--   * Datas gravadas como texto AAAAMMDD (ex.: '20250131')
--   * Exclusão lógica: D_E_L_E_T_ = '*' (registro excluído) ou ' ' (ativo)
--   * R_E_C_N_O_ = número do registro; R_E_C_D_E_L_ recebe o R_E_C_N_O_ quando o
--     registro é excluído (permite índice único mesmo com registros apagados)
--   * Campo *_FILIAL em branco = tabela compartilhada entre as filiais
-- =============================================================================
IF DB_ID('protheus_estudo') IS NULL
BEGIN
    CREATE DATABASE protheus_estudo;
END
GO
USE protheus_estudo;
GO

DROP TABLE IF EXISTS SA1010, SB1010, SBM010, SF4010, SF2010, SD2010;
GO

-- SA1 - Cadastro de clientes (compartilhada)
CREATE TABLE SA1010 (
    A1_FILIAL    VARCHAR(2)  NOT NULL DEFAULT '  ',
    A1_COD       VARCHAR(6)  NOT NULL DEFAULT ' ',
    A1_LOJA      VARCHAR(2)  NOT NULL DEFAULT ' ',
    A1_NOME      VARCHAR(40) NOT NULL DEFAULT ' ',
    A1_NREDUZ    VARCHAR(20) NOT NULL DEFAULT ' ',
    A1_PESSOA    VARCHAR(1)  NOT NULL DEFAULT ' ',   -- F = física, J = jurídica
    A1_TIPO      VARCHAR(1)  NOT NULL DEFAULT ' ',   -- F = cons. final, R = revendedor...
    A1_EST       VARCHAR(2)  NOT NULL DEFAULT ' ',
    A1_COD_MUN   VARCHAR(5)  NOT NULL DEFAULT ' ',   -- código IBGE do município
    A1_MUN       VARCHAR(60) NOT NULL DEFAULT ' ',
    A1_MSBLQL    VARCHAR(1)  NOT NULL DEFAULT ' ',   -- 1 = bloqueado, 2 = liberado
    D_E_L_E_T_   VARCHAR(1)  NOT NULL DEFAULT ' ',
    R_E_C_N_O_   INT         NOT NULL DEFAULT 0,
    R_E_C_D_E_L_ INT         NOT NULL DEFAULT 0,
    CONSTRAINT SA1010_PK PRIMARY KEY (R_E_C_N_O_)
);
CREATE UNIQUE INDEX SA1010_UNQ ON SA1010 (A1_FILIAL, A1_COD, A1_LOJA, R_E_C_D_E_L_);

-- SBM - Grupos de produtos (compartilhada)
CREATE TABLE SBM010 (
    BM_FILIAL    VARCHAR(2)  NOT NULL DEFAULT '  ',
    BM_GRUPO     VARCHAR(4)  NOT NULL DEFAULT ' ',
    BM_DESC      VARCHAR(30) NOT NULL DEFAULT ' ',
    D_E_L_E_T_   VARCHAR(1)  NOT NULL DEFAULT ' ',
    R_E_C_N_O_   INT         NOT NULL DEFAULT 0,
    R_E_C_D_E_L_ INT         NOT NULL DEFAULT 0,
    CONSTRAINT SBM010_PK PRIMARY KEY (R_E_C_N_O_)
);

-- SB1 - Cadastro de produtos (compartilhada)
CREATE TABLE SB1010 (
    B1_FILIAL    VARCHAR(2)  NOT NULL DEFAULT '  ',
    B1_COD       VARCHAR(15) NOT NULL DEFAULT ' ',
    B1_DESC      VARCHAR(30) NOT NULL DEFAULT ' ',
    B1_TIPO      VARCHAR(2)  NOT NULL DEFAULT ' ',   -- ME = mercadoria, PA = produto acabado...
    B1_UM        VARCHAR(2)  NOT NULL DEFAULT ' ',
    B1_GRUPO     VARCHAR(4)  NOT NULL DEFAULT ' ',   -- liga com SBM (BM_GRUPO)
    B1_PRV1      FLOAT       NOT NULL DEFAULT 0,     -- preço de venda
    B1_MSBLQL    VARCHAR(1)  NOT NULL DEFAULT ' ',
    D_E_L_E_T_   VARCHAR(1)  NOT NULL DEFAULT ' ',
    R_E_C_N_O_   INT         NOT NULL DEFAULT 0,
    R_E_C_D_E_L_ INT         NOT NULL DEFAULT 0,
    CONSTRAINT SB1010_PK PRIMARY KEY (R_E_C_N_O_)
);
CREATE UNIQUE INDEX SB1010_UNQ ON SB1010 (B1_FILIAL, B1_COD, R_E_C_D_E_L_);

-- SF4 - Tipos de Entrada e Saída (TES) (compartilhada)
CREATE TABLE SF4010 (
    F4_FILIAL    VARCHAR(2)  NOT NULL DEFAULT '  ',
    F4_CODIGO    VARCHAR(3)  NOT NULL DEFAULT ' ',
    F4_TIPO      VARCHAR(1)  NOT NULL DEFAULT ' ',   -- E = entrada, S = saída
    F4_DUPLIC    VARCHAR(1)  NOT NULL DEFAULT ' ',   -- S = gera duplicata (conta como faturamento)
    F4_ESTOQUE   VARCHAR(1)  NOT NULL DEFAULT ' ',   -- S = movimenta estoque
    F4_CF        VARCHAR(5)  NOT NULL DEFAULT ' ',   -- CFOP padrão
    F4_TEXTO     VARCHAR(20) NOT NULL DEFAULT ' ',
    D_E_L_E_T_   VARCHAR(1)  NOT NULL DEFAULT ' ',
    R_E_C_N_O_   INT         NOT NULL DEFAULT 0,
    R_E_C_D_E_L_ INT         NOT NULL DEFAULT 0,
    CONSTRAINT SF4010_PK PRIMARY KEY (R_E_C_N_O_)
);

-- SF2 - Cabeçalho das notas fiscais de saída (exclusiva por filial)
CREATE TABLE SF2010 (
    F2_FILIAL    VARCHAR(2)  NOT NULL DEFAULT ' ',
    F2_DOC       VARCHAR(9)  NOT NULL DEFAULT ' ',
    F2_SERIE     VARCHAR(3)  NOT NULL DEFAULT ' ',
    F2_CLIENTE   VARCHAR(6)  NOT NULL DEFAULT ' ',
    F2_LOJA      VARCHAR(2)  NOT NULL DEFAULT ' ',
    F2_EMISSAO   VARCHAR(8)  NOT NULL DEFAULT ' ',   -- AAAAMMDD
    F2_TIPO      VARCHAR(1)  NOT NULL DEFAULT ' ',   -- N = normal
    F2_EST       VARCHAR(2)  NOT NULL DEFAULT ' ',
    F2_VALMERC   FLOAT       NOT NULL DEFAULT 0,     -- valor das mercadorias
    F2_VALBRUT   FLOAT       NOT NULL DEFAULT 0,     -- valor bruto da nota
    D_E_L_E_T_   VARCHAR(1)  NOT NULL DEFAULT ' ',
    R_E_C_N_O_   INT         NOT NULL DEFAULT 0,
    R_E_C_D_E_L_ INT         NOT NULL DEFAULT 0,
    CONSTRAINT SF2010_PK PRIMARY KEY (R_E_C_N_O_)
);
CREATE UNIQUE INDEX SF2010_UNQ ON SF2010 (F2_FILIAL, F2_DOC, F2_SERIE, F2_CLIENTE, F2_LOJA, R_E_C_D_E_L_);

-- SD2 - Itens das notas fiscais de saída (exclusiva por filial)
CREATE TABLE SD2010 (
    D2_FILIAL    VARCHAR(2)  NOT NULL DEFAULT ' ',
    D2_DOC       VARCHAR(9)  NOT NULL DEFAULT ' ',
    D2_SERIE     VARCHAR(3)  NOT NULL DEFAULT ' ',
    D2_CLIENTE   VARCHAR(6)  NOT NULL DEFAULT ' ',
    D2_LOJA      VARCHAR(2)  NOT NULL DEFAULT ' ',
    D2_ITEM      VARCHAR(2)  NOT NULL DEFAULT ' ',
    D2_COD       VARCHAR(15) NOT NULL DEFAULT ' ',
    D2_UM        VARCHAR(2)  NOT NULL DEFAULT ' ',
    D2_QUANT     FLOAT       NOT NULL DEFAULT 0,
    D2_PRCVEN    FLOAT       NOT NULL DEFAULT 0,
    D2_TOTAL     FLOAT       NOT NULL DEFAULT 0,
    D2_TES       VARCHAR(3)  NOT NULL DEFAULT ' ',
    D2_CF        VARCHAR(5)  NOT NULL DEFAULT ' ',   -- CFOP do item
    D2_LOCAL     VARCHAR(2)  NOT NULL DEFAULT ' ',   -- armazém
    D2_EMISSAO   VARCHAR(8)  NOT NULL DEFAULT ' ',
    D2_TIPO      VARCHAR(1)  NOT NULL DEFAULT ' ',
    D_E_L_E_T_   VARCHAR(1)  NOT NULL DEFAULT ' ',
    R_E_C_N_O_   INT         NOT NULL DEFAULT 0,
    R_E_C_D_E_L_ INT         NOT NULL DEFAULT 0,
    CONSTRAINT SD2010_PK PRIMARY KEY (R_E_C_N_O_)
);
CREATE INDEX SD2010_DOC ON SD2010 (D2_FILIAL, D2_DOC, D2_SERIE, D2_CLIENTE, D2_LOJA, D2_COD, D2_ITEM);
CREATE INDEX SD2010_EMI ON SD2010 (D2_FILIAL, D2_EMISSAO);
GO
