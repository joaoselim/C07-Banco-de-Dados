import hashlib
from datetime import date, datetime

import mysql.connector

from conexao import conectar
from consultas import CONSULTAS
from entidades import ENTIDADES, campos_atualizacao, campos_filtro, campos_insercao, campos_visualizacao


IGNORAR = object()


def escolher(titulo, opcoes, permite_voltar=True):
    print(f"\n{titulo}")
    for chave, descricao in opcoes.items():
        print(f"{chave}. {descricao}")
    if permite_voltar:
        print("0. Voltar")
    while True:
        resposta = input("Opção: ").strip()
        if resposta in opcoes or (permite_voltar and resposta == "0"):
            return resposta
        print("Opção inválida.")


def converter_valor(texto, tipo):
    if tipo == "inteiro":
        return int(texto)
    if tipo == "data":
        return date.fromisoformat(texto)
    if tipo == "datahora":
        return datetime.fromisoformat(texto.replace(" ", "T"))
    return texto


def ler_campo(nome, campo, permitir_ignorar=False):
    while True:
        complemento = " (AAAA-MM-DD)" if campo.tipo == "data" else " (AAAA-MM-DD HH:MM:SS)" if campo.tipo == "datahora" else ""
        texto = input(f"{nome}{complemento}: ").strip()
        if not texto and permitir_ignorar:
            return IGNORAR
        if not texto and not campo.obrigatorio:
            return IGNORAR
        if texto.lower() == "null" and not campo.obrigatorio:
            return None
        if not texto:
            print("Este campo é obrigatório.")
            continue
        try:
            valor = converter_valor(texto, campo.tipo)
            if nome == "senha":
                return hashlib.sha256(texto.encode("utf-8")).hexdigest()
            return valor
        except ValueError:
            print("Valor inválido para este tipo de campo.")


def formatar(valor):
    if valor is None:
        return "NULL"
    if isinstance(valor, (datetime, date)):
        return valor.isoformat(sep=" ") if isinstance(valor, datetime) else valor.isoformat()
    return str(valor)


def exibir_linhas(linhas):
    if not linhas:
        print("Nenhum registro encontrado.")
        return
    colunas = list(linhas[0].keys())
    larguras = {
        coluna: min(34, max(len(coluna), *(len(formatar(linha[coluna])) for linha in linhas)))
        for coluna in colunas
    }

    def limitar(texto, largura):
        return texto if len(texto) <= largura else texto[: largura - 3] + "..."

    print(" | ".join(coluna.ljust(larguras[coluna]) for coluna in colunas))
    print("-+-".join("-" * larguras[coluna] for coluna in colunas))
    for linha in linhas:
        print(" | ".join(limitar(formatar(linha[coluna]), larguras[coluna]).ljust(larguras[coluna]) for coluna in colunas))
    print(f"\n{len(linhas)} registro(s).")


def consultar(conexao, sql, parametros=()):
    cursor = conexao.cursor(dictionary=True)
    try:
        cursor.execute(sql, parametros)
        return cursor.fetchall()
    finally:
        cursor.close()


def executar(conexao, sql, parametros=()):
    cursor = conexao.cursor()
    try:
        cursor.execute(sql, parametros)
        total = cursor.rowcount
        conexao.commit()
        return total
    except mysql.connector.Error:
        conexao.rollback()
        raise
    finally:
        cursor.close()


def inserir(conexao, entidade):
    valores = {}
    print("Deixe campos opcionais vazios para usar o padrão ou NULL quando permitido.")
    for nome, campo in campos_insercao(entidade).items():
        valor = ler_campo(nome, campo)
        if valor is not IGNORAR:
            valores[nome] = valor
    colunas = ", ".join(f"`{nome}`" for nome in valores)
    marcadores = ", ".join("%s" for _ in valores)
    comando = f"INSERT INTO `{entidade}` ({colunas}) VALUES ({marcadores})"
    print(f"{executar(conexao, comando, tuple(valores.values()))} registro inserido.")


def listar(conexao, entidade):
    colunas = ", ".join(f"`{nome}`" for nome in campos_visualizacao(entidade))
    resultado = consultar(conexao, f"SELECT {colunas} FROM `{entidade}` ORDER BY id")
    exibir_linhas(resultado)


def escolher_filtro(entidade, obrigatorio=False):
    campos = campos_filtro(entidade)
    opcoes = {str(i): nome for i, nome in enumerate(campos, start=1)}
    escolha = escolher("Filtrar por qual atributo?", opcoes, permite_voltar=not obrigatorio)
    if escolha == "0":
        return "", ()
    nome = opcoes[escolha]
    campo = campos[nome]
    valor = ler_campo(nome, campo)
    if campo.tipo == "texto":
        return f" WHERE `{nome}` LIKE %s", (f"%{valor}%",)
    return f" WHERE `{nome}` = %s", (valor,)


def buscar(conexao, entidade):
    filtro, parametros = escolher_filtro(entidade, obrigatorio=True)
    colunas = ", ".join(f"`{nome}`" for nome in campos_visualizacao(entidade))
    exibir_linhas(consultar(conexao, f"SELECT {colunas} FROM `{entidade}`{filtro} ORDER BY id", parametros))


def atualizar(conexao, entidade):
    campos = campos_atualizacao(entidade)
    if not campos:
        print("Não há campos editáveis nesta entidade.")
        return
    opcoes = {str(i): nome for i, nome in enumerate(campos, start=1)}
    escolha = escolher("Qual atributo deseja atualizar?", opcoes)
    if escolha == "0":
        return
    nome = opcoes[escolha]
    novo = ler_campo(nome, campos[nome])
    if novo is IGNORAR:
        print("Atualização cancelada. Use NULL para limpar um campo opcional.")
        return
    filtro, parametros = escolher_filtro(entidade)
    if not filtro:
        confirmacao = input("Sem filtro: TODOS os registros serão alterados. Digite ATUALIZAR TODOS: ").strip()
        if confirmacao != "ATUALIZAR TODOS":
            print("Operação cancelada.")
            return
    else:
        if input("Confirmar atualização? (s/N): ").strip().lower() != "s":
            print("Operação cancelada.")
            return
    total = executar(conexao, f"UPDATE `{entidade}` SET `{nome}` = %s{filtro}", (novo, *parametros))
    print(f"{total} registro(s) alterado(s).")


def excluir(conexao, entidade):
    while True:
        try:
            identificador = int(input("ID do registro a excluir (obrigatório): ").strip())
            if identificador < 1:
                raise ValueError
            break
        except ValueError:
            print("Informe um ID inteiro positivo.")
    existente = consultar(conexao, f"SELECT id FROM `{entidade}` WHERE id = %s", (identificador,))
    if not existente:
        print("Registro não encontrado.")
        return
    if input(f"Confirma exclusão de {entidade} ID {identificador}? (s/N): ").strip().lower() != "s":
        print("Operação cancelada.")
        return
    total = executar(conexao, f"DELETE FROM `{entidade}` WHERE id = %s", (identificador,))
    print(f"{total} registro(s) excluído(s).")


def menu_entidade(conexao, entidade):
    opcoes = {
        "1": "Cadastrar (CREATE)",
        "2": "Listar todos (READ)",
        "3": "Pesquisar com filtro (READ)",
        "4": "Atualizar com ou sem filtro (UPDATE)",
        "5": "Excluir por ID (DELETE)",
    }
    acoes = {"1": inserir, "2": listar, "3": buscar, "4": atualizar, "5": excluir}
    while True:
        escolha = escolher(f"Gerenciar {entidade}", opcoes)
        if escolha == "0":
            return
        try:
            acoes[escolha](conexao, entidade)
        except mysql.connector.Error as erro:
            conexao.rollback()
            print(f"Operação não realizada pelo MySQL ({erro.errno}): {erro.msg}")


def menu_consultas(conexao):
    opcoes = {chave: titulo for chave, (titulo, _) in CONSULTAS.items()}
    while True:
        escolha = escolher("Consultas e relatórios", opcoes)
        if escolha == "0":
            return
        try:
            exibir_linhas(consultar(conexao, CONSULTAS[escolha][1]))
        except mysql.connector.Error as erro:
            print(f"Falha na consulta: {erro.msg}")


def registrar_flag(conexao):
    try:
        usuario = int(input("ID do usuário: ").strip())
        desafio = int(input("ID do desafio: ").strip())
    except ValueError:
        print("IDs inválidos.")
        return
    resposta = input("Flag enviada: ").strip()
    cursor = conexao.cursor(dictionary=True)
    try:
        cursor.callproc("sp_registrar_submissao", [usuario, desafio, resposta])
        for resultado in cursor.stored_results():
            exibir_linhas(resultado.fetchall())
        conexao.commit()
    except mysql.connector.Error as erro:
        conexao.rollback()
        print(f"Submissão recusada: {erro.msg}")
    finally:
        cursor.close()


def encerrar_competicao(conexao):
    try:
        identificador = int(input("ID da competição: ").strip())
    except ValueError:
        print("ID inválido.")
        return
    if input("Encerrar e calcular o ranking? (s/N): ").strip().lower() != "s":
        return
    cursor = conexao.cursor()
    try:
        cursor.callproc("sp_encerrar_competicao", [identificador])
        conexao.commit()
        print("Competição encerrada e posições calculadas.")
    except mysql.connector.Error as erro:
        conexao.rollback()
        print(f"Não foi possível encerrar: {erro.msg}")
    finally:
        cursor.close()


def main():
    try:
        conexao = conectar()
    except (mysql.connector.Error, ValueError) as erro:
        print(f"Erro de conexão: {erro}")
        print("Verifique o MySQL, a criação do banco e as credenciais do arquivo .env.")
        return
    nomes = list(ENTIDADES)
    opcoes = {str(i): f"CRUD - {nome}" for i, nome in enumerate(nomes, start=1)}
    opcoes.update({"8": "JOINS e ranking", "9": "Registrar submissão pela procedure", "10": "Encerrar competição pela procedure"})
    try:
        while True:
            escolha = escolher("CTF Manager", opcoes)
            if escolha == "0":
                break
            if escolha == "8":
                menu_consultas(conexao)
            elif escolha == "9":
                registrar_flag(conexao)
            elif escolha == "10":
                encerrar_competicao(conexao)
            else:
                menu_entidade(conexao, nomes[int(escolha) - 1])
    except (KeyboardInterrupt, EOFError):
        print("\nEncerrando a aplicação.")
    finally:
        conexao.close()


if __name__ == "__main__":
    main()
