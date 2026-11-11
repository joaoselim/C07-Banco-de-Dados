
DROP DATABASE IF EXISTS CTF;
CREATE DATABASE CTF;
USE CTF;

CREATE TABLE Competicao(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    nome VARCHAR(45) NOT NULL,
    dataInicio DATETIME NOT NULL,
    dataFim DATETIME NOT NULL,
    status VARCHAR(20)
);

CREATE TABLE Equipe(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    nome VARCHAR(45) NOT NULL,
    dataCriacao DATE,
    pontuacao INT DEFAULT 0
);

CREATE TABLE Usuario(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    nome VARCHAR(45) NOT NULL,
    nickname VARCHAR(45) NOT NULL UNIQUE,
    email VARCHAR(45) NOT NULL UNIQUE,
    senha VARCHAR(255) NOT NULL,
    dataCadastro DATE,
    idEquipe INT,
    FOREIGN KEY (idEquipe) REFERENCES Equipe(id)
);

CREATE TABLE Desafio(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    titulo VARCHAR(100) NOT NULL,
    descricao VARCHAR(100) NOT NULL,
    categoria VARCHAR(45) NOT NULL,
    dificuldade VARCHAR(255) NOT NULL,
    pontuacao INT,
    flag VARCHAR(45),
    idCompeticao INT NOT NULL,
    FOREIGN KEY (idCompeticao) REFERENCES Competicao(id)
);

CREATE TABLE Regulamento(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    descricao VARCHAR(2000),
    pontuacaoMinima INT,
    idCompeticao INT NOT NULL UNIQUE,
    FOREIGN KEY (idCompeticao) REFERENCES Competicao(id)
);

CREATE TABLE Submissao(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    resposta VARCHAR(45) NOT NULL,
    dataHora DATETIME,
    correta TINYINT,
    idUsuario INT NOT NULL,
    idDesafio INT NOT NULL,
    FOREIGN KEY (idUsuario) REFERENCES Usuario(id),
    FOREIGN KEY (idDesafio) REFERENCES Desafio(id)
);

CREATE TABLE inscricaoEquipe(
    id INT PRIMARY KEY AUTO_INCREMENT NOT NULL,
    dataInscricao DATETIME,
    pontuacaoFinal INT,
    posicaoFinal INT,
    idEquipe INT NOT NULL,
    idCompeticao INT NOT NULL,
    FOREIGN KEY (idEquipe) REFERENCES Equipe(id),
    FOREIGN KEY (idCompeticao) REFERENCES Competicao(id),
    UNIQUE (idEquipe, idCompeticao)
);

SELECT
	c.nome,
    c.dataInicio,
    c.dataFim,
    r.descricao
FROM Competicao c JOIN Regulamento r ON c.id = r.idCompeticao;

SELECT 
	e.nome,
    u.nome
FROM Equipe e JOIN Usuario u ON e.id = u.idEquipe;

SELECT
	c.nome,
    e.nome
FROM Competicao c LEFT JOIN inscricaoEquipe i ON c.id = i.idCompeticao
JOIN Equipe e ON e.id = i.idEquipe;
    



