# Relatórios de Faturamento em T-SQL no padrão TOTVS Protheus

![SQL Server](https://img.shields.io/badge/SQL%20Server-T--SQL-CC2927?logo=microsoftsqlserver&logoColor=white)
![Protheus](https://img.shields.io/badge/TOTVS-Protheus-0F4C81)
![Python](https://img.shields.io/badge/Python-gerador%20de%20dados-3776AB?logo=python&logoColor=white)
![Licença](https://img.shields.io/badge/licen%C3%A7a-MIT-green)

Consultas T-SQL que um analista de suporte ou de BI escreve no dia a dia sobre o banco
do ERP **TOTVS Protheus**: faturamento por cliente e mês, curva ABC de produtos,
auditoria de notas excluídas e checagens de integridade entre cabeçalho e itens da
nota fiscal.

> ⚠️ **Todos os dados deste repositório são FICTÍCIOS.** Foram gerados por um script
> Python com semente fixa ([`gerador/gerar_dados.py`](gerador/gerar_dados.py)). Não há
> dados de nenhuma empresa ou cliente real, e todos os nomes de clientes trazem a
> palavra "FICTICIO". Só os **nomes de tabelas e campos** seguem o padrão do Protheus.

## Tabelas usadas

| Tabela (empresa 01) | Alias | Conteúdo | Compartilhada? |
|---|---|---|---|
| `SA1010` | SA1 | Cadastro de clientes | Sim (`A1_FILIAL` em branco) |
| `SB1010` | SB1 | Cadastro de produtos | Sim |
| `SBM010` | SBM | Grupos de produtos | Sim |
| `SF4010` | SF4 | TES: Tipos de Entrada e Saída | Sim |
| `SF2010` | SF2 | Cabeçalho das notas fiscais de saída | Não (por filial) |
| `SD2010` | SD2 | Itens das notas fiscais de saída | Não (por filial) |

```mermaid
erDiagram
    SF2010 ||--|{ SD2010 : "F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA"
    SA1010 ||--o{ SF2010 : "A1_COD+A1_LOJA = F2_CLIENTE+F2_LOJA"
    SB1010 ||--o{ SD2010 : "B1_COD = D2_COD"
    SBM010 ||--o{ SB1010 : "BM_GRUPO = B1_GRUPO"
    SF4010 ||--o{ SD2010 : "F4_CODIGO = D2_TES"
```

Campos usados: `A1_COD`, `A1_LOJA`, `A1_NOME`, `A1_EST`, `A1_MUN`, `A1_MSBLQL`,
`B1_COD`, `B1_DESC`, `B1_GRUPO`, `BM_GRUPO`, `BM_DESC`, `F4_CODIGO`, `F4_DUPLIC`,
`F4_CF`, `F2_DOC`, `F2_SERIE`, `F2_EMISSAO`, `F2_VALMERC`, `F2_VALBRUT`, `D2_DOC`,
`D2_ITEM`, `D2_COD`, `D2_QUANT`, `D2_PRCVEN`, `D2_TOTAL`, `D2_TES`, `D2_CF`,
`D2_EMISSAO`, `D2_TIPO`. As tabelas reais têm muitos outros campos; aqui ficaram só os
necessários para os relatórios.

## Convenções do Protheus que as consultas respeitam

| Convenção | Como aparece no SQL |
|---|---|
| Nome físico = alias + empresa + `0` | `SA1` da empresa `01` é a tabela `SA1010` |
| Exclusão lógica | registro excluído fica no banco com `D_E_L_E_T_ = '*'`; toda consulta filtra `D_E_L_E_T_ = ' '` em **todas** as tabelas do `JOIN` |
| Filial | tabelas exclusivas têm o código da filial (`D2_FILIAL = '01'`); compartilhadas ficam com o campo em branco (`A1_FILIAL = '  '`). No ADVPL isso é o `xFilial()` |
| Chave do cliente | código + loja (`A1_COD` + `A1_LOJA`) |
| Datas | texto `AAAAMMDD` (`D2_EMISSAO = '20250131'`); filtros por período usam `BETWEEN '20250101' AND '20251231'`, e `CONVERT(DATE, campo, 112)` quando precisa de data de verdade |
| Campos caractere | tamanho fixo, completados com espaços: use `RTRIM` para exibir |
| Faturamento | itens de notas normais (`D2_TIPO = 'N'`) com TES que gera duplicata (`F4_DUPLIC = 'S'`). Bonificações e remessas (`F4_DUPLIC = 'N'`) ficam de fora |
| `R_E_C_N_O_` / `R_E_C_D_E_L_` | número do registro; ao excluir, `R_E_C_D_E_L_` recebe o `R_E_C_N_O_`, o que permite um novo registro ativo com a mesma chave |

## Consultas

| Arquivo | Pergunta | Técnicas |
|---|---|---|
| [01_faturamento_cliente_mes](consultas/01_faturamento_cliente_mes.sql) | Quanto os 10 maiores clientes faturaram em cada mês de 2025? | pivot com `SUM(CASE)`, `ROW_NUMBER` |
| [02_faturamento_mensal_filial](consultas/02_faturamento_mensal_filial.sql) | Como evolui o faturamento de cada filial, mês a mês e contra o ano anterior? | `LAG` com `PARTITION BY` |
| [03_curva_abc_produtos](consultas/03_curva_abc_produtos.sql) | Quais produtos concentram o faturamento (curva ABC)? | `RANK`, `SUM() OVER`, % acumulado |
| [04_notas_excluidas](consultas/04_notas_excluidas.sql) | Quantas notas de saída foram excluídas por mês e quanto valiam? | filtro `D_E_L_E_T_ = '*'`, agregação condicional |
| [05_inconsistencias_suporte](consultas/05_inconsistencias_suporte.sql) | Há notas com itens ativos e cabeçalho excluído, ou com valor do cabeçalho diferente da soma dos itens? | `EXISTS`, `NOT EXISTS`, `UNION ALL` |
| [06_clientes_sem_compra](consultas/06_clientes_sem_compra.sql) | Quais clientes ativos estão há mais de 90 dias sem comprar? | `CONVERT(..., 112)`, `DATEDIFF`, `LEFT JOIN` |
| [07_faturamento_grupo_tes](consultas/07_faturamento_grupo_tes.sql) | Quanto cada grupo faturou dentro e fora do estado e quanto saiu em bonificação? | `JOIN` com SF4/SBM, CFOP 5xxx/6xxx |

A saída de cada consulta, executada sobre a base fictícia, está em
[`resultados/`](resultados/).

## O que a base fictícia simula

- 2 filiais, 80 clientes em cidades da Paraíba, Pernambuco e Rio Grande do Norte, 28
  produtos de rede e telecom em 4 grupos e 1.800 notas fiscais de jan/2024 a dez/2025.
- 3 TES: `501` venda dentro da UF (CFOP 5102), `502` venda fora da UF (CFOP 6102) e
  `910` remessa em bonificação (CFOP 5910, não gera duplicata).
- 60 notas excluídas (3,3%), com `D_E_L_E_T_ = '*'` no cabeçalho e nos itens.
- Problemas inseridos **de propósito** para as consultas de suporte encontrarem: uma nota
  excluída com os itens ainda ativos, duas notas com o valor do cabeçalho diferente da
  soma dos itens e um cliente com cadastro antigo excluído (mesmo código e loja,
  `D_E_L_E_T_ = '*'`).

Como os dados são sintéticos, os números servem só para conferir as consultas, não
representam nenhum negócio real. Exemplos do que as consultas retornam: faturamento de
R$ 2,54 mi em 2024 e R$ 2,80 mi em 2025; 9 dos 28 produtos formam a classe A da curva
ABC; e a consulta 05 encontra exatamente as 3 inconsistências inseridas.

## Como executar

### No SQL Server

1. Rode [`sql/01_criar_tabelas.sql`](sql/01_criar_tabelas.sql). Ele cria o banco de
   estudo `protheus_estudo` e as tabelas.
2. Rode [`sql/02_dados_ficticios.sql`](sql/02_dados_ficticios.sql) (INSERTs gerados).
3. Execute as consultas de [`consultas/`](consultas/).

> Em um Protheus real, rode só as consultas (nunca os scripts de `sql/`) e, de
> preferência, numa base de homologação ou réplica de leitura. Confira o código da
> empresa no nome das tabelas (`SA1010`, `SA1020`...) e se as tabelas são
> compartilhadas ou exclusivas no seu ambiente (no Configurador, ou pelo `xFilial`).

### Gerar a base de novo

```bash
pip install -r requirements.txt
python gerador/gerar_dados.py     # recria dados/*.csv e sql/02_dados_ficticios.sql
```

Com a mesma semente (42), o resultado é sempre o mesmo.

## Como foi testado

[`testes/validar.py`](testes/validar.py) roda sem SQL Server:

1. lê todos os scripts com o parser T-SQL do [sqlglot](https://github.com/tobymao/sqlglot);
2. carrega os CSVs num PostgreSQL, traduz cada consulta T-SQL para PostgreSQL, executa
   e grava a saída em `resultados/`;
3. recalcula em pandas, de forma independente, o faturamento total, o de 2025, o dos 10
   maiores clientes, o total por grupo, as notas excluídas e as inconsistências, e
   compara com o que as consultas retornaram. Todos os valores batem.

```bash
PGDATABASE=protheus python testes/validar.py
```

Limitação: a tradução automática não reproduz todas as particularidades do SQL Server
(por exemplo, a comparação de texto ignorando espaços à direita). Por isso as consultas
usam literais com o tamanho exato do campo (`'  '`, `' '`), que funcionam nos dois
bancos.

## Estrutura

```
protheus-faturamento-sql/
├── gerador/gerar_dados.py     # base fictícia com semente fixa
├── dados/                     # CSVs gerados (SA1010, SB1010, SBM010, SF4010, SF2010, SD2010)
├── sql/
│   ├── 01_criar_tabelas.sql   # estrutura no padrão Protheus
│   └── 02_dados_ficticios.sql # INSERTs gerados
├── consultas/                 # 7 relatórios em T-SQL
├── resultados/                # saída das consultas
└── testes/validar.py
```

## Projetos relacionados

- **[bi-vendas-ecommerce-olist](https://github.com/almeidasantosdev/bi-vendas-ecommerce-olist)**: ETL em Python, modelo estrela e painel no Power BI com dados públicos reais.
- **[sql-analise-vendas-ecommerce](https://github.com/almeidasantosdev/sql-analise-vendas-ecommerce)**: o mesmo modelo construído e analisado em SQL, em T-SQL e PostgreSQL.
- **[protheus-faturamento-sql](https://github.com/almeidasantosdev/protheus-faturamento-sql)**: relatórios em T-SQL no padrão Protheus (este repositório).

## Autor

**Kleidson Almeida Santos**
[LinkedIn](https://www.linkedin.com/in/almeidasantosdev) · [GitHub](https://github.com/almeidasantosdev)

TOTVS e Protheus são marcas da TOTVS S.A. Este é um projeto de estudo independente, sem
vínculo com a TOTVS. Licença [MIT](LICENSE).
