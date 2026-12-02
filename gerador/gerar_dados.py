"""Gera uma base FICTÍCIA de faturamento no padrão de tabelas do TOTVS Protheus.

ATENÇÃO: todos os dados são sintéticos, gerados com semente fixa. Não há dados de
nenhuma empresa real. Os nomes de clientes são inventados e trazem "FICTICIO".

Tabelas geradas (empresa 01 -> sufixo 010):
  SA1010  clientes                SB1010  produtos
  SBM010  grupos de produtos      SF4010  TES (tipos de entrada e saída)
  SF2010  cabeçalho das NFs de saída
  SD2010  itens das NFs de saída

Saídas: dados/*.csv e sql/02_dados_ficticios.sql (INSERTs para SQL Server).
Uso:  python gerador/gerar_dados.py
"""
from datetime import date, timedelta
from pathlib import Path

import numpy as np
import pandas as pd

SEMENTE = 42
RAIZ = Path(__file__).resolve().parents[1]
DIR_DADOS = RAIZ / "dados"
ARQ_SQL = RAIZ / "sql" / "02_dados_ficticios.sql"
rng = np.random.default_rng(SEMENTE)

FILIAIS = ["01", "02"]            # 01 = matriz, 02 = filial (fictícias)
FILIAL_COMPARTILHADA = "  "       # SA1, SB1, SBM e SF4 compartilhadas entre filiais
INICIO, FIM = date(2024, 1, 1), date(2025, 12, 31)


def campo(valor, tamanho):
    """Campos caractere do Protheus têm tamanho fixo, completados com espaços."""
    return str(valor)[:tamanho].ljust(tamanho)


# ------------------------------------------------------------------ SBM / SB1
GRUPOS = {
    "0001": "EQUIPAMENTOS DE REDE",
    "0002": "CABOS E CONECTORES",
    "0003": "ENERGIA E PROTECAO",
    "0004": "ACESSORIOS",
}
PRODUTOS = [  # (descrição, grupo, unidade, preço base)
    ("ROTEADOR WIFI DUAL BAND", "0001", "UN", 189.90),
    ("ROTEADOR WIFI 6 AX1500", "0001", "UN", 329.00),
    ("ONU GPON 1 PORTA", "0001", "UN", 119.00),
    ("ONU GPON WIFI DUAL BAND", "0001", "UN", 239.00),
    ("SWITCH 8 PORTAS GIGABIT", "0001", "UN", 149.90),
    ("SWITCH 24 PORTAS GERENCIAVEL", "0001", "UN", 1290.00),
    ("ACCESS POINT TETO", "0001", "UN", 459.00),
    ("OLT GPON 8 PORTAS", "0001", "UN", 8900.00),
    ("RADIO ENLACE 5GHZ", "0001", "UN", 690.00),
    ("CABO DE REDE CAT6 CAIXA 305M", "0002", "CX", 689.00),
    ("CABO DE REDE CAT5E CAIXA 305M", "0002", "CX", 429.00),
    ("CABO DROP FIBRA 1FO 1KM", "0002", "RL", 349.00),
    ("CONECTOR RJ45 CAT6 PCT 100", "0002", "PC", 89.90),
    ("CONECTOR SC APC PCT 10", "0002", "PC", 39.90),
    ("PATCH CORD CAT6 1,5M", "0002", "UN", 12.50),
    ("CORDAO OPTICO SC APC 3M", "0002", "UN", 9.90),
    ("SPLITTER OPTICO 1X8", "0002", "UN", 45.00),
    ("CAIXA DE EMENDA OPTICA", "0002", "UN", 119.00),
    ("NOBREAK 1200VA", "0003", "UN", 749.00),
    ("NOBREAK 600VA", "0003", "UN", 419.00),
    ("FONTE POE 24V", "0003", "UN", 29.90),
    ("DPS PROTETOR DE SURTO", "0003", "UN", 54.90),
    ("BATERIA 12V 7AH", "0003", "UN", 99.00),
    ("RACK PAREDE 5U", "0004", "UN", 289.00),
    ("ORGANIZADOR DE CABOS 1U", "0004", "UN", 34.90),
    ("ALICATE DE CRIMPAR RJ45", "0004", "UN", 69.90),
    ("TESTADOR DE CABO DE REDE", "0004", "UN", 49.90),
    ("ABRACADEIRA NYLON PCT 100", "0004", "PC", 14.90),
]

sbm = pd.DataFrame({
    "BM_FILIAL": FILIAL_COMPARTILHADA,
    "BM_GRUPO": list(GRUPOS),
    "BM_DESC": [campo(d, 30) for d in GRUPOS.values()],
})

sb1 = pd.DataFrame({
    "B1_FILIAL": FILIAL_COMPARTILHADA,
    "B1_COD": [campo(f"PRD{n:05d}", 15) for n in range(1, len(PRODUTOS) + 1)],
    "B1_DESC": [campo(p[0], 30) for p in PRODUTOS],
    "B1_TIPO": "ME",                                  # ME = mercadoria para revenda
    "B1_UM": [p[2] for p in PRODUTOS],
    "B1_GRUPO": [p[1] for p in PRODUTOS],
    "B1_PRV1": [p[3] for p in PRODUTOS],
    "B1_MSBLQL": "2",                                 # 2 = não bloqueado
})
sb1.loc[sb1["B1_DESC"].str.startswith("RADIO ENLACE"), "B1_MSBLQL"] = "1"  # produto bloqueado

# ------------------------------------------------------------------ SA1
SEGMENTOS = ["PROVEDOR", "MERCADINHO", "ESCRITORIO", "CLINICA", "ESCOLA",
             "LOJA", "CONDOMINIO", "OFICINA", "FARMACIA", "PADARIA"]
CIDADES = [  # (município, UF, código IBGE sem UF, peso)
    ("CAMPINA GRANDE", "PB", "04009", 30), ("JOAO PESSOA", "PB", "07507", 20),
    ("PATOS", "PB", "10306", 6), ("SOUSA", "PB", "16109", 4),
    ("GUARABIRA", "PB", "06504", 4), ("QUEIMADAS", "PB", "12603", 4),
    ("RECIFE", "PE", "11606", 10), ("CARUARU", "PE", "04106", 8),
    ("NATAL", "RN", "08102", 8), ("MOSSORO", "RN", "08003", 6),
]
N_CLIENTES = 80
pesos_cid = np.array([c[3] for c in CIDADES], dtype=float)
idx_cid = rng.choice(len(CIDADES), N_CLIENTES, p=pesos_cid / pesos_cid.sum())
segs = rng.choice(SEGMENTOS, N_CLIENTES)
pessoa = np.where(rng.random(N_CLIENTES) < 0.85, "J", "F")
sa1 = pd.DataFrame({
    "A1_FILIAL": FILIAL_COMPARTILHADA,
    "A1_COD": [f"{n:06d}" for n in range(1, N_CLIENTES + 1)],
    "A1_LOJA": "01",
    "A1_NOME": [campo(f"{s} FICTICIO {n:03d}" + (" LTDA" if p == "J" else ""), 40)
                for n, (s, p) in enumerate(zip(segs, pessoa), start=1)],
    "A1_NREDUZ": [campo(f"{s[:10]} FIC {n:03d}", 20) for n, s in enumerate(segs, start=1)],
    "A1_PESSOA": pessoa,
    # Tipo do cliente: R = revendedor (provedores), F = consumidor final
    "A1_TIPO": np.where(segs == "PROVEDOR", "R", "F"),
    "A1_EST": [CIDADES[i][1] for i in idx_cid],
    "A1_COD_MUN": [CIDADES[i][2] for i in idx_cid],
    "A1_MUN": [campo(CIDADES[i][0], 60) for i in idx_cid],
    "A1_MSBLQL": np.where(rng.random(N_CLIENTES) < 0.05, "1", "2"),
})
# Peso de compra por cliente: poucos clientes compram muito (efeito Pareto)
peso_cliente = rng.pareto(1.3, N_CLIENTES) + 0.2
peso_cliente[segs == "PROVEDOR"] *= 4

# ------------------------------------------------------------------ SF4 (TES)
sf4 = pd.DataFrame({
    "F4_FILIAL": FILIAL_COMPARTILHADA,
    "F4_CODIGO": ["501", "502", "910"],
    "F4_TIPO": "S",                                    # S = saída
    "F4_DUPLIC": ["S", "S", "N"],                      # gera duplicata (financeiro)?
    "F4_ESTOQUE": ["S", "S", "S"],
    "F4_CF": ["5102", "6102", "5910"],
    "F4_TEXTO": [campo("VENDA MERCADORIA DENTRO UF", 20),
                 campo("VENDA MERCADORIA FORA UF", 20),
                 campo("REMESSA BONIFICACAO", 20)],
})

# ------------------------------------------------------------------ SF2 / SD2
dias = (FIM - INICIO).days + 1
datas = [INICIO + timedelta(int(d)) for d in range(dias)]
# Sazonalidade: mais vendas no 2º semestre e crescimento de 2024 para 2025
peso_data = np.array([(1.0 + 0.25 * (d.month >= 8) + 0.35 * (d.year == 2025))
                      * (0.15 if d.weekday() == 6 else 1.0) for d in datas])
N_NOTAS = 1800
datas_nf = sorted(rng.choice(len(datas), N_NOTAS, p=peso_data / peso_data.sum()))

prob_prod = rng.dirichlet(np.ones(len(sb1)) * 0.6)
cab, itens = [], []
seq = {f: 0 for f in FILIAIS}
recno_f2 = recno_d2 = 0
for di in datas_nf:
    emissao = datas[di].strftime("%Y%m%d")
    filial = "01" if rng.random() < 0.65 else "02"
    seq[filial] += 1
    doc = f"{seq[filial]:09d}"
    serie = campo("1", 3)
    ic = rng.choice(N_CLIENTES, p=peso_cliente / peso_cliente.sum())
    cli = sa1.iloc[ic]
    tes = "501" if cli["A1_EST"] == "PB" else "502"
    excluida = rng.random() < 0.03                     # NF excluída (cancelada)
    n_itens = int(rng.integers(1, 6))
    prods = rng.choice(len(sb1), n_itens, replace=False, p=prob_prod)
    total_merc = 0.0
    for k, ip in enumerate(prods, start=1):
        prod = sb1.iloc[ip]
        qtd = int(rng.choice([1, 1, 2, 3, 5, 10, 20])) if prod["B1_PRV1"] < 500 else 1
        if cli["A1_TIPO"] == "R":
            qtd *= int(rng.choice([1, 2, 5]))
        preco = round(float(prod["B1_PRV1"]) * float(rng.uniform(0.9, 1.05)), 2)
        tes_item = "910" if rng.random() < 0.02 else tes   # alguns itens em bonificação
        total = round(qtd * preco, 2)
        recno_d2 += 1
        itens.append({
            "D2_FILIAL": filial, "D2_DOC": doc, "D2_SERIE": serie,
            "D2_CLIENTE": cli["A1_COD"], "D2_LOJA": cli["A1_LOJA"],
            "D2_ITEM": f"{k:02d}", "D2_COD": prod["B1_COD"], "D2_UM": prod["B1_UM"],
            "D2_QUANT": qtd, "D2_PRCVEN": preco, "D2_TOTAL": total,
            "D2_TES": tes_item, "D2_CF": sf4.set_index("F4_CODIGO").loc[tes_item, "F4_CF"],
            "D2_LOCAL": "01", "D2_EMISSAO": emissao, "D2_TIPO": "N",
            "D_E_L_E_T_": "*" if excluida else " ", "R_E_C_N_O_": recno_d2,
            "R_E_C_D_E_L_": recno_d2 if excluida else 0,
        })
        total_merc += total
    recno_f2 += 1
    cab.append({
        "F2_FILIAL": filial, "F2_DOC": doc, "F2_SERIE": serie,
        "F2_CLIENTE": cli["A1_COD"], "F2_LOJA": cli["A1_LOJA"],
        "F2_EMISSAO": emissao, "F2_TIPO": "N", "F2_EST": cli["A1_EST"],
        "F2_VALMERC": round(total_merc, 2), "F2_VALBRUT": round(total_merc, 2),
        "D_E_L_E_T_": "*" if excluida else " ", "R_E_C_N_O_": recno_f2,
        "R_E_C_D_E_L_": recno_f2 if excluida else 0,
    })

sf2, sd2 = pd.DataFrame(cab), pd.DataFrame(itens)

# Inconsistências SIMULADAS para os exemplos de consultas de suporte:
# 1) duas NFs com F2_VALMERC diferente da soma dos itens
ativos = sf2.index[sf2["D_E_L_E_T_"] == " "]
for i in rng.choice(ativos, 2, replace=False):
    sf2.loc[i, ["F2_VALMERC", "F2_VALBRUT"]] = round(sf2.loc[i, "F2_VALMERC"] + 150.0, 2)
# 2) uma NF excluída cujos itens ficaram ativos na SD2 (exclusão incompleta)
excl = sf2[sf2["D_E_L_E_T_"] == "*"].iloc[0]
mask = (sd2["D2_FILIAL"] == excl["F2_FILIAL"]) & (sd2["D2_DOC"] == excl["F2_DOC"])
sd2.loc[mask, "D_E_L_E_T_"] = " "
sd2.loc[mask, "R_E_C_D_E_L_"] = 0
# 3) um cliente excluído (D_E_L_E_T_ = '*') que ainda tem cadastro duplicado ativo
sa1["D_E_L_E_T_"] = " "
sa1["R_E_C_N_O_"] = range(1, len(sa1) + 1)
sa1["R_E_C_D_E_L_"] = 0
dup = sa1.iloc[[0]].copy()
dup["A1_NOME"] = campo("NOME ANTIGO FICTICIO 001", 40)
dup["D_E_L_E_T_"], dup["R_E_C_N_O_"] = "*", len(sa1) + 1
dup["R_E_C_D_E_L_"] = dup["R_E_C_N_O_"]
sa1 = pd.concat([sa1, dup], ignore_index=True)

for df in (sb1, sbm, sf4):
    df["D_E_L_E_T_"] = " "
    df["R_E_C_N_O_"] = range(1, len(df) + 1)
    df["R_E_C_D_E_L_"] = 0

TABELAS = {"SA1010": sa1, "SB1010": sb1, "SBM010": sbm, "SF4010": sf4,
           "SF2010": sf2, "SD2010": sd2}


def salvar():
    DIR_DADOS.mkdir(exist_ok=True)
    for nome, df in TABELAS.items():
        df.to_csv(DIR_DADOS / f"{nome}.csv", index=False, sep=";", encoding="utf-8")
        print(f"  [csv] dados/{nome}.csv: {len(df)} linhas")

    def lit(v):
        if isinstance(v, (int, np.integer)):
            return str(int(v))
        if isinstance(v, (float, np.floating)):
            return repr(round(float(v), 2))
        return "'" + str(v).replace("'", "''") + "'"

    linhas = ["-- =============================================================================",
              "-- 02_dados_ficticios.sql (SQL Server / T-SQL)",
              "-- DADOS FICTÍCIOS gerados por gerador/gerar_dados.py (semente fixa = 42).",
              "-- Não editar à mão: rode o gerador novamente para recriar este arquivo.",
              "-- =============================================================================",
              "SET NOCOUNT ON;", ""]
    for nome, df in TABELAS.items():
        linhas.append(f"DELETE FROM {nome};")
        cols = ", ".join(df.columns)
        for ini in range(0, len(df), 500):       # INSERT ... VALUES aceita até 1000 linhas
            bloco = df.iloc[ini:ini + 500]
            valores = ",\n".join("    (" + ", ".join(lit(v) for v in linha) + ")"
                                 for linha in bloco.itertuples(index=False))
            linhas.append(f"INSERT INTO {nome} ({cols}) VALUES\n{valores};")
        linhas.append("")
    ARQ_SQL.write_text("\n".join(linhas) + "\n", encoding="utf-8")
    print(f"  [sql] {ARQ_SQL.relative_to(RAIZ)}")


if __name__ == "__main__":
    salvar()
