CONSULTAS = {
    "1": (
        "1:1 - Competicoes e regulamentos",
        """
        SELECT c.id, c.nome AS competicao, r.descricao AS regulamento,
               r.pontuacaoMinima AS pontos_minimos
        FROM Competicao AS c
        JOIN Regulamento AS r ON r.idCompeticao = c.id
        ORDER BY c.id
        """,
    ),
    "2": (
        "1:N - Equipes e seus usuarios",
        """
        SELECT e.id, e.nome AS equipe, COUNT(u.id) AS total_usuarios,
               GROUP_CONCAT(u.nickname ORDER BY u.nickname SEPARATOR ', ') AS participantes
        FROM Equipe AS e
        LEFT JOIN Usuario AS u ON u.idEquipe = e.id
        GROUP BY e.id, e.nome
        ORDER BY e.id
        """,
    ),
    "3": (
        "N:M - Equipes inscritas em competicoes",
        """
        SELECT c.nome AS competicao, e.nome AS equipe,
               i.dataInscricao, i.pontuacaoFinal, i.posicaoFinal
        FROM Competicao AS c
        JOIN inscricaoEquipe AS i ON i.idCompeticao = c.id
        JOIN Equipe AS e ON e.id = i.idEquipe
        ORDER BY c.nome, e.nome
        """,
    ),
    "4": (
        "Ranking das competicoes",
        """
        SELECT competicao, equipe, pontos, posicaoAtual, posicaoFinal, status
        FROM vw_ranking_ctf
        ORDER BY idCompeticao, posicaoAtual, equipe
        """,
    ),
}
