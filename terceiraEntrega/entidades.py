from dataclasses import dataclass


@dataclass(frozen=True)
class Campo:
    tipo: str = "texto"
    obrigatorio: bool = True
    editavel: bool = True
    visivel: bool = True
    filtravel: bool = True


ENTIDADES = {
    "Competicao": {
        "nome": Campo(),
        "dataInicio": Campo("datahora"),
        "dataFim": Campo("datahora"),
        "status": Campo(obrigatorio=False),
    },
    "Equipe": {
        "nome": Campo(),
        "dataCriacao": Campo("data"),
        "pontuacao": Campo("inteiro", False, False),
    },
    "Usuario": {
        "nome": Campo(),
        "nickname": Campo(),
        "email": Campo(),
        "senha": Campo(visivel=False, filtravel=False),
        "dataCadastro": Campo("data"),
        "idEquipe": Campo("inteiro", False),
    },
    "Regulamento": {
        "descricao": Campo(),
        "pontuacaoMinima": Campo("inteiro", False),
        "idCompeticao": Campo("inteiro"),
    },
    "Desafio": {
        "titulo": Campo(),
        "descricao": Campo(),
        "categoria": Campo(),
        "dificuldade": Campo(),
        "pontuacao": Campo("inteiro"),
        "flag": Campo(visivel=False, filtravel=False),
        "idCompeticao": Campo("inteiro"),
    },
    "Submissao": {
        "resposta": Campo(visivel=False, filtravel=False),
        "dataHora": Campo("datahora", False),
        "correta": Campo("inteiro", False, False),
        "idUsuario": Campo("inteiro"),
        "idDesafio": Campo("inteiro"),
    },
    "inscricaoEquipe": {
        "dataInscricao": Campo("datahora", False),
        "pontuacaoFinal": Campo("inteiro", False, False),
        "posicaoFinal": Campo("inteiro", False, False),
        "idEquipe": Campo("inteiro", True, False),
        "idCompeticao": Campo("inteiro", True, False),
    },
}


CAMPOS_OBRIGATORIOS_INSERCAO = {
    "inscricaoEquipe": ("idEquipe", "idCompeticao"),
}


def campos_insercao(entidade):
    campos = ENTIDADES[entidade]
    extras = CAMPOS_OBRIGATORIOS_INSERCAO.get(entidade, ())
    return {nome: campo for nome, campo in campos.items() if campo.editavel or nome in extras}


def campos_atualizacao(entidade):
    return {nome: campo for nome, campo in ENTIDADES[entidade].items() if campo.editavel}


def campos_filtro(entidade):
    resultado = {"id": Campo("inteiro")}
    resultado.update({nome: campo for nome, campo in ENTIDADES[entidade].items() if campo.filtravel})
    return resultado


def campos_visualizacao(entidade):
    return ["id"] + [nome for nome, campo in ENTIDADES[entidade].items() if campo.visivel]
