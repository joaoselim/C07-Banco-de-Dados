DROP DATABASE IF EXISTS CTF;
CREATE DATABASE CTF CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE CTF;

CREATE TABLE Competicao (
    id INT NOT NULL AUTO_INCREMENT,
    nome VARCHAR(45) NOT NULL,
    dataInicio DATETIME NOT NULL,
    dataFim DATETIME NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Planejada',
    PRIMARY KEY (id),
    CONSTRAINT chk_competicao_datas CHECK (dataFim > dataInicio),
    CONSTRAINT chk_competicao_status
        CHECK (status IN ('Planejada', 'Em andamento', 'Encerrada'))
);

CREATE TABLE Equipe (
    id INT NOT NULL AUTO_INCREMENT,
    nome VARCHAR(45) NOT NULL,
    dataCriacao DATE NOT NULL,
    pontuacao INT NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    CONSTRAINT uq_equipe_nome UNIQUE (nome),
    CONSTRAINT chk_equipe_pontuacao CHECK (pontuacao >= 0)
);

CREATE TABLE Usuario (
    id INT NOT NULL 
AUTO_INCREMENT,
    nome VARCHAR(45) NOT NULL,
    nickname VARCHAR(45) NOT NULL,
    email VARCHAR(45) NOT NULL,
    senha VARCHAR(255) NOT NULL,
    dataCadastro DATE NOT NULL,
    idEquipe INT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_usuario_nickname UNIQUE (nickname),
    CONSTRAINT uq_usuario_email UNIQUE (email),
    CONSTRAINT fk_usuario_equipe FOREIGN KEY (idEquipe) REFERENCES Equipe(id)
);

CREATE TABLE Desafio (
    id INT NOT NULL AUTO_INCREMENT,
    titulo VARCHAR(100) NOT NULL,
    descricao VARCHAR(1000) NOT NULL,
    categoria VARCHAR(45) NOT NULL,
    dificuldade VARCHAR(45) NOT NULL,
    pontuacao INT NOT NULL,
    flag VARCHAR(45) NOT NULL,
    idCompeticao INT NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT chk_desafio_pontuacao CHECK (pontuacao > 0),
    CONSTRAINT fk_desafio_competicao
        FOREIGN KEY (idCompeticao) REFERENCES Competicao(id)
);


CREATE TABLE Regulamento (
    id INT NOT NULL AUTO_INCREMENT,
    descricao VARCHAR(2000) NOT NULL,
    pontuacaoMinima INT NULL,
    idCompeticao INT NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_regulamento_competicao UNIQUE (idCompeticao),
    CONSTRAINT chk_regulamento_pontuacao
        CHECK (pontuacaoMinima IS NULL OR pontuacaoMinima >= 0),
    CONSTRAINT fk_regulamento_competicao
        FOREIGN KEY (idCompeticao) REFERENCES Competicao(id)
);

CREATE TABLE Submissao (
    id INT NOT NULL AUTO_INCREMENT,
    resposta VARCHAR(45) NOT NULL,
    dataHora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    correta TINYINT(1) NOT NULL DEFAULT 0,
    idUsuario INT NOT NULL,
    idDesafio INT NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT chk_submissao_correta CHECK (correta IN (0, 1)),
    CONSTRAINT fk_submissao_usuario FOREIGN KEY (idUsuario) REFERENCES Usuario(id),
    CONSTRAINT fk_submissao_desafio FOREIGN KEY (idDesafio) REFERENCES Desafio(id),
    INDEX idx_submissao_desafio_correta (idDesafio, correta)
);

    id INT NOT NULL AUTO_INCREMENT,
    dataInscricao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    pontuacaoFinal INT NOT NULL 
DEFAULT 0,
    posicaoFinal INT NULL,
    idEquipe INT NOT NULL,
    idCompeticao INT NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uq_inscricao_equipe_competicao UNIQUE (idEquipe, idCompeticao),
    CONSTRAINT chk_inscricao_pontuacao CHECK (pontuacaoFinal >= 0),
    CONSTRAINT chk_inscricao_posicao CHECK (posicaoFinal IS NULL OR posicaoFinal > 0),
    CONSTRAINT fk_inscricao_equipe FOREIGN KEY (idEquipe) REFERENCES Equipe(id),
    CONSTRAINT fk_inscricao_competicao
        FOREIGN KEY (idCompeticao) REFERENCES Competicao(id)
);

DELIMITER $$

CREATE TRIGGER trg_validar_submissao
BEFORE INSERT ON Submissao
FOR EACH ROW
BEGIN
    DECLARE vEquipe INT DEFAULT NULL;
    DECLARE vCompeticao INT DEFAULT NULL;
    DECLARE vFlag VARCHAR(45) DEFAULT NULL;

    SELECT u.idEquipe INTO vEquipe
    FROM Usuario u
    WHERE u.id = NEW.idUsuario;

    SELECT d.idCompeticao, d.flag INTO vCompeticao, vFlag
    FROM Desafio d
    WHERE d.id = NEW.idDesafio;

    IF vEquipe IS NULL OR vCompeticao IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Usuario sem equipe ou desafio inexistente.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM inscricaoEquipe i
        WHERE i.idEquipe = vEquipe AND i.idCompeticao = vCompeticao
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A equipe nao esta inscrita nessa competicao.';
    END IF;

    SET NEW.correta = IF(BINARY NEW.resposta = BINARY vFlag, 1, 0);
END$$

CREATE TRIGGER trg_pontuar_submissao
AFTER INSERT ON Submissao
FOR EACH ROW
BEGIN
    DECLARE vEquipe INT;
    DECLARE vCompeticao INT;
    DECLARE vPontos INT;
    DECLARE vAcertosAnteriores INT DEFAULT 0;

    IF NEW.correta = 1 THEN
        SELECT u.idEquipe INTO vEquipe
        FROM Usuario u
        WHERE u.id = NEW.idUsuario;

        SELECT d.idCompeticao, d.pontuacao INTO vCompeticao, vPontos
        FROM Desafio d
        WHERE d.id = NEW.idDesafio;

        SELECT COUNT(*) INTO vAcertosAnteriores
        FROM Submissao s
        JOIN Usuario u ON u.id = s.idUsuario
        WHERE s.idDesafio = NEW.idDesafio
          AND s.correta = 1
          AND u.idEquipe = vEquipe
          AND s.id <> NEW.id;

        IF vAcertosAnteriores = 0 THEN
            UPDATE inscricaoEquipe
            SET pontuacaoFinal = pontuacaoFinal + vPontos
            WHERE idEquipe = vEquipe AND idCompeticao = vCompeticao;

            UPDATE Equipe
            SET pontuacao = pontuacao + vPontos
            WHERE id = vEquipe;
        END IF;
    END IF;
END$$

DELIMITER ;

INSERT INTO Competicao (nome, dataInicio, dataFim, status) VALUES
('CTF Inatel 2026',       '2026-09-10 09:00:00', '2026-09-12 20:00:00', 'Em 
andamento'),
('CTF Universitario',     '2026-10-20 09:00:00', '2026-10-22 20:00:00', 'Em andamento'),
('Novembro Seguro',       '2026-11-10 09:00:00', '2026-11-15 20:00:00', 'Em andamento'),
('CTF Blue Team',         '2026-12-03 09:00:00', '2026-12-05 20:00:00', 'Planejada'),
('CTF Web Offensive',     '2026-12-10 09:00:00', '2026-12-12 20:00:00', 'Planejada'),
('CTF Verao 2027',        '2027-01-14 09:00:00', '2027-01-16 20:00:00', 'Planejada');

INSERT INTO Equipe (nome, 
dataCriacao) VALUES
('Duckware',   '2026-08-01'),
('NullPointers',  '2026-08-03'),
('RootForce',     '2026-08-05'),
('PacketNinjas',  '2026-08-08'),
('HexMasters',    '2026-08-10'),
('ShellShock',    '2026-08-12'),
('CyberWolve',    '2026-08-15');

-- SHA2 neste conjunto de dados serve apenas para nao armazenar uma senha de
-- exemplo em texto puro. Em producao, usar hash lento com salt (Argon2/bcrypt).
INSERT INTO Usuario (nome, nickname, email, senha, dataCadastro, idEquipe) VALUES
('Ana Souza',       'ana_root',     'ana@ctf.exemplo',     SHA2('demo_01', 256), '2026-08-16', 1),
('Bruno Lima',      'brun0x',       'bruno@ctf.exemplo',   SHA2('demo_02', 256), '2026-08-16', 1),
('Carla Dias',      'carla_hex',    'carla@ctf.exemplo',   SHA2('demo_03', 256), '2026-08-17', 2),
('Diego Alves',     'd1eg0',        'diego@ctf.exemplo',   SHA2('demo_04', 256), '2026-08-17', 2),
('Elisa Rocha',     'elisa_ctf',    'elisa@ctf.exemplo',   
SHA2('demo_05', 256), '2026-08-18', 3),
('Felipe Costa',    'felipe_bits',  'felipe@ctf.exemplo',  SHA2('demo_06', 256), '2026-08-18', 3),
('Giovana Melo',    'gio_packets',  'giovana@ctf.exemplo', SHA2('demo_07', 256), '2026-08-19', 4),
('Hugo Martins',    'hugo_net',     'hugo@ctf.exemplo',    SHA2('demo_08', 256), '2026-08-19', 4),
('Isabela Nunes',   'isa_crypto',   'isabela@ctf.exemplo', SHA2('demo_09', 256), '2026-08-20', 5),
('Joao Ribeiro',    'joao_web',     'joao@ctf.exemplo',    SHA2('demo_10', 256), '2026-08-20', 5),
('Karen Ferreira',  'karen_shell',  'karen@ctf.exemplo',   SHA2('demo_11', 256), '2026-08-21', 6),
('Lucas Pereira',   'lucas_bin',    'lucas@ctf.exemplo',   SHA2('demo_12', 256), '2026-08-21', 6);

INSERT INTO Regulamento (descricao, pontuacaoMinima, idCompeticao) VALUES
('Cada desafio pontua uma vez por equipe. Sem compartilhamento de 
flags.', 200, 1),
('Classificacao por pontos; empate mantem a mesma colocacao.', 150, 2),
('Permitida colaboracao entre integrantes da mesma equipe.', 200, 3),
('Desafios de defesa e analise de incidentes; ataques fora do escopo proibidos.', 100, 4),
('Exploracoes apenas nas aplicacoes disponibilizadas pela organizacao.', 100, 5),
('Ganha a equipe com maior pontuacao ao fim do periodo.', 200, 6);

INSERT INTO Desafio
    (titulo, descricao, categoria, dificuldade, pontuacao, flag, idCompeticao)
VALUES
('SQL Injection Basica', 'Encontre uma falha de consulta na aplicacao.', 'Web', 'Facil', 100, 'FLAG{SQL_SEM_MEDO}', 1),
('Analise de Logs', 'Identifique a pista nos registros do servidor.', 'Forense', 'Medio', 200, 'FLAG{LOGS_REVELAM}', 1),
('Base64 Reverso', 'Recupere a mensagem codificada.', 'Crypto', 'Facil', 150, 'FLAG{BASE64_REVERSO}', 1),
('Senha Oculta', 'Analise o programa e descubra a 
senha.', 'Reverse', 'Facil', 100, 'FLAG{SENHA_OCULTA}', 2),
('Pacote Perdido', 'Investigue um arquivo de captura de rede.', 'Forense', 'Medio', 180, 'FLAG{PACOTE_PERDIDO}', 2),
('JWT Desprotegido', 'Analise a validacao de um token JWT.', 'Web', 'Medio', 200, 'FLAG{JWT_LIVRE}', 3),
('Dump de Memoria', 'Localize um segredo em um dump de memoria.', 'Forense', 'Dificil', 300, 'FLAG{MEMORIA_REVELADA}', 3),
('Cifra de Cesar', 'Decifre uma mensagem de deslocamento.', 'Crypto', 'Facil', 120, 'FLAG{CESAR_3}', 3),
('Phishing Detectado', 'Identifique indicadores de comprometimento.', 'Blue Team', 'Facil', 150, 'FLAG{PHISHING_IDENTIFICADO}', 4),
('Regras de Firewall', 'Encontre a regra de bloqueio correta.', 'Blue Team', 'Medio', 220, 'FLAG{FIREWALL_SEGURO}', 4),
('XSS Refletido', 'Identifique o ponto de injecao no site de teste.', 'Web', 'Facil', 140, 'FLAG{XSS_CONTROLADO}', 5),
('Cookie Inseguro', 'Analise as configuracoes de sessao da aplicacao.', 'Web', 'Medio', 160, 'FLAG{COOKIE_SEGURO}', 5),
('Criptografia de Verao', 
'Descubra a chave de uma cifra simples.', 'Crypto', 'Medio', 250, 'FLAG{VERAO_CRYPTO}', 6);

INSERT INTO inscricaoEquipe (dataInscricao, idEquipe, idCompeticao) VALUES
('2026-09-01 10:00:00', 1, 1),
('2026-09-01 11:00:00', 2, 1),
('2026-09-02 09:00:00', 3, 1),
('2026-10-01 10:00:00', 1, 2),
('2026-10-01 11:00:00', 4, 2),
('2026-10-02 09:00:00', 5, 2),
('2026-11-01 10:00:00', 2, 3),
('2026-11-01 11:00:00', 3, 3),
('2026-11-02 09:00:00', 6, 3),
('2026-11-07 10:00:00', 4, 4),
('2026-11-07 11:00:00', 7, 4),
('2026-11-08 09:00:00', 5, 5),
('2026-11-08 10:00:00', 6, 5);

INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (1, 1, 'FLAG{SQL_SEM_MEDO}',     '2026-09-10 10:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (2, 1, 'FLAG{SQL_SEM_MEDO}',     
'2026-09-10 10:05:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (1, 2, 'FLAG{TESTE}',            '2026-09-10 11:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (2, 2, 'FLAG{LOGS_REVELAM}',     '2026-09-10 11:30:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (3, 1, 'FLAG{TENTATIVA}',        '2026-09-10 12:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, 
dataHora) VALUES
    (4, 1, 'FLAG{SQL_SEM_MEDO}',     '2026-09-10 12:30:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (5, 3, 'FLAG{BASE64_REVERSO}',   '2026-09-10 13:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (7, 4, 'FLAG{SENHA_OCULTA}',     '2026-10-20 10:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (9, 5, 'FLAG{PACOTE_PERDIDO}',   '2026-10-20 10:30:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (1, 4, 'FLAG{SENHA_OCULTA}',     '2026-10-20 11:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (4, 6, 'FLAG{JWT_LIVRE}',        '2026-11-11 11:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (5, 7, 'FLAG{MEMORIA_REVELADA}', '2026-11-11 12:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, 
dataHora) VALUES
    (12, 8, 'FLAG{INCORRETA}',       '2026-11-11 12:30:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (11, 8, 'FLAG{CESAR_3}',         '2026-11-11 13:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (6, 7, 'FLAG{ERRADA}',           '2026-11-11 14:00:00');
INSERT INTO Submissao (idUsuario, idDesafio, resposta, dataHora) VALUES
    (3, 6, 'FLAG{TENTATIVA}',        '2026-11-11 15:00:00');

UPDATE Equipe
SET nome = 'CyberWolves'
WHERE id = 7;

DELETE FROM Submissao
WHERE idUsuario = 3 AND idDesafio = 1 AND correta = 0;

DELIMITER $$

CREATE PROCEDURE sp_registrar_submissao (
    IN pIdUsuario INT,
    IN pIdDesafio INT,
    IN pResposta VARCHAR(45)
)
BEGIN
    INSERT INTO Submissao (idUsuario, idDesafio, resposta)
    VALUES (pIdUsuario, pIdDesafio, pResposta);

    SELECT s.id AS idSubmissao,
           s.idUsuario,
           s.idDesafio,
           s.correta,
           s.dataHora
    FROM Submissao s
    WHERE s.id = LAST_INSERT_ID();
END$$

CREATE PROCEDURE sp_encerrar_competicao (IN 
pIdCompeticao INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Competicao WHERE id = pIdCompeticao) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Competicao inexistente.';
    END IF;

    UPDATE inscricaoEquipe i
    JOIN (
        SELECT id,
               RANK() OVER (
                   PARTITION BY idCompeticao
                   ORDER BY pontuacaoFinal DESC
               ) AS colocacao
        FROM inscricaoEquipe
    ) AS ranking ON ranking.id = i.id
    SET i.posicaoFinal = ranking.colocacao
    WHERE i.idCompeticao = pIdCompeticao;

    UPDATE Competicao
    SET status = 'Encerrada'
    WHERE id = pIdCompeticao;
END$$

DELIMITER ;

CALL sp_registrar_submissao(3, 8, 'FLAG{CESAR_3}');

CALL sp_encerrar_competicao(1);
CALL sp_encerrar_competicao(2);

DELIMITER $$

CREATE FUNCTION fn_pontuacao_equipe (
    pIdEquipe INT,
    pIdCompeticao INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE vTotal INT DEFAULT 0;

    SELECT COALESCE(SUM(d.pontuacao), 0) INTO vTotal
    FROM Desafio d
    WHERE d.idCompeticao = pIdCompeticao
      AND EXISTS (
          SELECT 1
          FROM Submissao s
          JOIN Usuario u ON u.id = s.idUsuario
          WHERE s.idDesafio = d.id
            AND s.correta = 1
            AND u.idEquipe = pIdEquipe
      );

    RETURN vTotal;
END$$

DELIMITER ;

CREATE VIEW vw_ranking_ctf AS
SELECT c.id AS idCompeticao,
       c.nome AS competicao,
       c
