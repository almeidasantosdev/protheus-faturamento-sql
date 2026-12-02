"""Testa os scripts T-SQL deste repositório sem precisar de um SQL Server.

1. Sintaxe: lê sql/*.sql e consultas/*.sql com o parser T-SQL do sqlglot.
2. Execução: carrega os CSVs fictícios num PostgreSQL, traduz cada consulta
   T-SQL para PostgreSQL com o sqlglot, executa e salva a saída em resultados/.
3. Conferência: recalcula os números principais em pandas, de forma
   independente, e compara com o resultado das consultas.

Uso: python testes/validar.py   (conexão via PGHOST, PGPORT, PGUSER, PGDATABASE)
"""
import re
import sys
from pathlib import Path

import pandas as pd
import psycopg
import sqlglot
import sqlglot.errors

sqlglot.logger.setLevel("ERROR")
RAIZ = Path(__file__).resolve().parents[1]
TIPOS_NUMERICOS = {"B1_PRV1", "F2_VALMERC", "F2_VALBRUT", "D2_QUANT", "D2_PRCVEN",
                   "D2_TOTAL"}
TIPOS_INTEIROS = {"R_E_C_N_O_", "R_E_C_D_E_L_"}


def lotes(sql):
    return [b for b in re.split(r"^\s*GO\s*$", sql, flags=re.M | re.I) if b.strip()]


def ler_csv(nome):
    # keep_default_na=False preserva os campos com espaços (ex.: D_E_L_E_T_ = ' ')
    df = pd.read_csv(RAIZ / "dados" / f"{nome}.csv", sep=";", dtype=str,
                     keep_default_na=False)
    for c in df.columns:
        if c in TIPOS_NUMERICOS:
            df[c] = df[c].astype(float)
        elif c in TIPOS_INTEIROS:
            df[c] = df[c].astype(int)
    return df


def carregar(cur, tabelas):
    for nome, df in tabelas.items():
        cols = ", ".join(
            f"{c} {'NUMERIC(18, 4)' if c in TIPOS_NUMERICOS else 'INT' if c in TIPOS_INTEIROS else 'VARCHAR'}"
            for c in df.columns)
        cur.execute(f"DROP TABLE IF EXISTS {nome}; CREATE TABLE {nome} ({cols})")
        with cur.copy(f"COPY {nome} FROM STDIN") as cp:
            for linha in df.itertuples(index=False):
                cp.write_row(linha)


def formatar(colunas, linhas):
    df = pd.DataFrame(linhas, columns=colunas)
    return df.to_string(index=False) + f"\n({len(df)} linhas)\n"


def main():
    falhas = 0
    print("== 1. Sintaxe T-SQL (sqlglot)")
    for arq in sorted([*RAIZ.glob("sql/*.sql"), *RAIZ.glob("consultas/*.sql")]):
        try:
            n = sum(len([s for s in sqlglot.parse(lote, read="tsql") if s])
                    for lote in lotes(arq.read_text(encoding="utf-8")))
            print(f"  [OK] {arq.relative_to(RAIZ)} ({n} instruções)")
        except sqlglot.errors.ParseError as e:
            falhas += 1
            print(f"  [FALHOU] {arq.relative_to(RAIZ)}: {str(e).splitlines()[0]}")

    tabelas = {n: ler_csv(n) for n in ["SA1010", "SB1010", "SBM010", "SF4010",
                                       "SF2010", "SD2010"]}
    resultados = {}
    print("== 2. Execução das consultas (traduzidas para PostgreSQL)")
    with psycopg.connect() as con:
        cur = con.cursor()
        # No SQL Server do Protheus os valores são FLOAT; no teste usamos NUMERIC,
        # porque o ROUND(valor, casas) do PostgreSQL só aceita NUMERIC.
        carregar(cur, tabelas)
        con.commit()
        (RAIZ / "resultados").mkdir(exist_ok=True)
        for arq in sorted(RAIZ.glob("consultas/*.sql")):
            sql = sqlglot.transpile(arq.read_text(encoding="utf-8"), read="tsql",
                                    write="postgres")[0]
            try:
                cur.execute(sql)
                colunas = [d.name for d in cur.description]
                linhas = cur.fetchall()
            except Exception as e:  # noqa: BLE001
                con.rollback()
                falhas += 1
                print(f"  [ERRO] {arq.name}: {str(e).splitlines()[0]}")
                continue
            resultados[arq.stem] = pd.DataFrame(linhas, columns=colunas)
            (RAIZ / "resultados" / f"{arq.stem}.txt").write_text(
                formatar(colunas, linhas), encoding="utf-8")
            print(f"  [OK] {arq.name}: {len(linhas)} linhas -> resultados/{arq.stem}.txt")

    print("== 3. Conferência independente em pandas")
    sd2, sf2, sf4 = tabelas["SD2010"], tabelas["SF2010"], tabelas["SF4010"]
    fat = sd2[(sd2["D_E_L_E_T_"] == " ") & (sd2["D2_TIPO"] == "N")
              & sd2["D2_TES"].isin(sf4.loc[sf4["F4_DUPLIC"] == "S", "F4_CODIGO"])]
    fat25 = fat[fat["D2_EMISSAO"].str[:4] == "2025"]

    def conferir(nome, esperado, obtido):
        nonlocal falhas
        ok = abs(float(esperado) - float(obtido)) < 0.02
        falhas += not ok
        print(f"  [{'OK' if ok else 'DIFERENTE'}] {nome}: pandas={esperado:,.2f} "
              f"consulta={float(obtido):,.2f}")

    r2 = resultados["02_faturamento_mensal_filial"]
    conferir("faturamento total (todas as filiais e meses)", fat["D2_TOTAL"].sum(),
             r2["faturamento"].sum())
    r3 = resultados["03_curva_abc_produtos"]
    conferir("faturamento 2025 (curva ABC)", fat25["D2_TOTAL"].sum(), r3["faturamento"].sum())
    top10 = fat25.groupby(["D2_CLIENTE"])["D2_TOTAL"].sum().nlargest(10).sum()
    conferir("faturamento 2025 dos 10 maiores clientes", top10,
             resultados["01_faturamento_cliente_mes"]["total_ano"].sum())
    r4 = resultados["04_notas_excluidas"]
    conferir("notas excluídas (D_E_L_E_T_ = '*')", (sf2["D_E_L_E_T_"] == "*").sum(),
             r4["notas_excluidas"].sum())
    r7 = resultados["07_faturamento_grupo_tes"]
    conferir("faturado 2025 por grupo", fat25["D2_TOTAL"].sum(), r7["faturado"].sum())
    r5 = resultados["05_inconsistencias_suporte"]
    # O gerador insere 3 ocorrências: 2 cabeçalhos com valor divergente e 1 nota
    # excluída cujos itens ficaram ativos.
    conferir("ocorrências de inconsistência", 3, len(r5))

    print("Resultado:", "tudo OK" if falhas == 0 else f"{falhas} falha(s)")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
