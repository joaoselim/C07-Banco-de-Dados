# CTF Manager — Banco de Dados C07

Projeto acadêmico de gerenciamento de competições **CTF (Capture The Flag)**, com banco de dados **MySQL 8.0+** e aplicação interativa em **Python**.

## Integrantes

- Felipe Penha Pereira Duarte
- João Amback Kovacsik Selim

## Entregas consolidadas

| Entrega | Arquivo | Conteúdo |
|---|---|---|
| 1 — Modelagem | `primeiraEntrega.mwb` | Modelo desenvolvido no MySQL Workbench |
| 2 — SQL | `segundaEntrega.sql` | Banco, tabelas, dados iniciais, JOINs, DML, usuários, ROLE, procedures, função, view e triggers |
| 3 — Integração | `terceiraEntrega/` | Sistema Python com CRUD das sete entidades e consultas ao MySQL |
| Apresentação | `ROTEIRO_VIDEO.md` | Roteiro de demonstração e divisão das falas |

## Tema e modelo

O CTF Manager representa uma plataforma em que participantes integram equipes, competem em eventos de segurança da informação, resolvem desafios e enviam flags. O banco possui **sete tabelas**:

| Tabela | Finalidade |
|---|---|
| `Competicao` | Eventos, datas e status |
| `Equipe` | Equipes participantes e pontuação acumulada |
| `Usuario` | Participantes, identificadores e associação à equipe |
| `Regulamento` | Regras de cada competição |
| `Desafio` | Questões, categorias, dificuldade, flags e pontos |
| `Submissao` | Tentativas de resolução de desafios |
| `inscricaoEquipe` | Inscrição de equipes em competições e pontuações da participação |

Os relacionamentos obrigatórios aparecem no modelo e nas consultas:

- **1:1:** `Competicao` ↔ `Regulamento` pela chave estrangeira única `Regulamento.idCompeticao`.
- **1:N:** `Equipe` → `Usuario`, além de `Competicao` → `Desafio`, `Usuario` → `Submissao` e `Desafio` → `Submissao`.
- **N:M:** `Equipe` ↔ `Competicao`, implementado com `inscricaoEquipe` e a restrição única para impedir inscrição duplicada.

## Preparação do banco de dados

1. Instale e inicie o **MySQL Server 8.0 ou superior**. O **MySQL Workbench** é recomendado para visualizar o banco.
2. Abra o arquivo `segundaEntrega.sql` no Workbench com uma conexão administrativa local, por exemplo `root`.
3. Execute o **script completo**. Ele cria o banco `CTF`, as sete tabelas, os dados de exemplo, os objetos programáveis, uma ROLE e duas contas de leitura.
4. Atualize a visualização dos esquemas e confira as tabelas em `CTF`.

**Atenção:** o script utiliza `DROP DATABASE IF EXISTS CTF`. Portanto, **apaga o banco `CTF` anterior e o recria**. Não execute novamente após cadastrar dados que queira preservar. Para criar ROLE, usuários e conceder permissões, é necessário executar com uma conta administrativa.

O script insere pelo menos cinco registros em **cada** tabela, incluindo submissões corretas e incorretas. As senhas e flags dos exemplos são fictícias e servem apenas à demonstração acadêmica.

## Como executar a terceira entrega

**Requisitos:** Python 3.10+ e MySQL 8.0+ em execução.

Abra um terminal dentro da pasta `terceiraEntrega` e execute:

```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
```

Edite o arquivo **`terceiraEntrega/.env`**, preenchendo `DB_USER` e `DB_PASSWORD` de acordo com sua instalação. O padrão do nome do banco é `CTF`. Depois execute:

```powershell
python main.py
```

No Linux/macOS, use `python3 -m venv .venv`, `source .venv/bin/activate` e `cp .env.example .env` antes do mesmo comando de execução.

Exemplo de configuração:

```dotenv
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=sua_senha_local
DB_NAME=CTF
```

**Importante:** as contas `analista_ctf` e `auditor_ctf` criadas pela entrega 2 possuem apenas acesso de leitura. Use para a aplicação uma conta com permissões de **SELECT, INSERT, UPDATE, DELETE e EXECUTE**, por exemplo a conta administrativa do laboratório. O arquivo `.env` está ignorado pelo Git e **não deve ser enviado ao repositório**.

## Funcionalidades do menu

O menu principal permite gerenciar **as sete entidades**. Cada submenu oferece:

1. **CREATE:** cadastro de novos registros.
2. **READ — geral:** exibição de todos os registros da tabela.
3. **READ — filtro:** pesquisa por ID, nome e outros atributos permitidos; campos de texto utilizam `LIKE`.
4. **UPDATE:** alteração de um atributo com filtro ou sem filtro. A opção sem filtro exige a confirmação exata `ATUALIZAR TODOS`.
5. **DELETE:** exclusão **obrigatoriamente filtrada por ID**, seguida de confirmação.

Os comandos de escrita utilizam parâmetros vinculados (`%s`) para os valores e uma lista fixa de tabelas e colunas válidas. As ações são confirmadas por `COMMIT` ou revertidas em caso de erro pelo `ROLLBACK`.

Campos derivados, como `Equipe.pontuacao`, `Submissao.correta` e `inscricaoEquipe.pontuacaoFinal`, não são editáveis diretamente pelo menu. O vínculo de uma inscrição também fica fixo após o cadastro; para mudar a inscrição, remova-a e cadastre outra, desde que não existam submissões associadas. As senhas dos usuários e as flags dos desafios não são exibidas nas listagens. A exclusão de um registro que possua dependências pode ser recusada pelas chaves estrangeiras; remova primeiro os dependentes quando for apropriado.

O menu **JOINS e ranking** oferece:

| Opção | Relacionamento | Consulta |
|---|---|---|
| 1 | 1:1 | Competições e seus regulamentos |
| 2 | 1:N | Equipes e usuários, com contagem e apelidos |
| 3 | N:M | Competições, inscrições e equipes |
| 4 | Relatório | Classificação pela view `vw_ranking_ctf` |

Existem também opções para registrar uma submissão pela procedure `sp_registrar_submissao` e para encerrar uma competição pela procedure `sp_encerrar_competicao`.

## Documentação da segunda entrega

### DDL e integridade

Foram criadas as sete tabelas com chaves primárias `AUTO_INCREMENT`, chaves estrangeiras, restrições `UNIQUE`, valores padrão e validações `CHECK`. Exemplos: nickname e e-mail únicos, pontos não negativos, fim da competição posterior ao início e uma única inscrição por par equipe/competição.

### DML

- **INSERT:** popula competições, equipes, usuários, regulamentos, desafios, inscrições e submissões para permitir testar relacionamentos e funcionalidades.
- **UPDATE:** corrige um erro de escrita no nome da equipe de exemplo (`CyberWolve` → `CyberWolves`) utilizando `WHERE id = 7`.
- **DELETE:** remove uma submissão de teste incorreta por filtro específico. Essa exclusão não afeta a pontuação porque a tentativa estava incorreta.

### Objetos SQL

| Objeto | Objetivo |
|---|---|
| `trg_validar_submissao` | Validar a inscrição da equipe e conferir se a resposta corresponde à flag antes de inserir |
| `trg_pontuar_submissao` | Conceder pontos apenas pela primeira solução correta de um desafio por equipe |
| `trg_validar_atualizacao_submissao` | Validar alterações em submissões e recalcular se a resposta está correta |
| `trg_pontuar_atualizacao_submissao` | Reajustar os pontos ao alterar respostas, desafios ou autores |
| `trg_pontuar_exclusao_submissao` | Descontar pontos ao apagar a última solução correta de uma equipe |
| `trg_proteger_equipe_usuario` | Evitar mudança de equipe após um usuário ter enviado submissões |
| `trg_proteger_desafio` | Evitar alteração de flag, pontos ou competição de desafios já submetidos |
| `trg_proteger_inscricao_atualizacao` | Evitar mudança do par equipe/competição de uma inscrição |
| `trg_proteger_inscricao_exclusao` | Impedir exclusão de uma inscrição que possua submissões associadas |
| `sp_registrar_submissao` | Centralizar o envio de flags e retornar o resultado |
| `sp_encerrar_competicao` | Marcar competição como encerrada e calcular posições, mantendo empates por `RANK()` |
| `fn_pontuacao_equipe` | Calcular pontuação a partir das submissões, sem duplicar soluções |
| `vw_ranking_ctf` | Reunir competição, equipe, pontos e posições em uma consulta reutilizável |

As triggers adicionais da terceira entrega permitem que operações CRUD sobre as submissões preservem a coerência entre `Equipe.pontuacao`, `inscricaoEquipe.pontuacaoFinal` e os resultados calculados pelas submissões. As posições finais são recalculadas quando a procedure de encerramento é executada.

### Segurança e usuários

A ROLE `role_ctf_leitura` concede acesso de consulta às tabelas públicas selecionadas e à view de ranking, sem expor `Usuario.senha` ou `Desafio.flag`. Ela é atribuída a duas contas fictícias de leitura: `analista_ctf` e `auditor_ctf`. Em uma implantação real, substitua as credenciais demonstrativas por senhas fortes e use hashing apropriado de senhas (por exemplo, Argon2 ou bcrypt); o SHA-256 empregado aqui não é adequado para armazenar senhas de produção.

### Implementações extras

O projeto inclui validação de inscrição no envio de submissões, pontuação automática que evita premiação duplicada, ranking com empates, verificação da pontuação pela função SQL, confirmações para operações perigosas no menu e proteção contra mudanças que invalidariam registros históricos.

## Como demonstrar a integração no vídeo

1. No **Python**, abra o CRUD de `Equipe` e cadastre uma equipe de teste.
2. No **MySQL Workbench**, execute `SELECT * FROM CTF.Equipe;` e mostre que a equipe foi inserida no banco.
3. No **Workbench**, altere o nome da equipe criada, usando o ID real exibido na consulta: `UPDATE CTF.Equipe SET nome = 'Equipe Demonstracao SQL' WHERE id = ID_REAL;`.
4. Volte ao **Python**, liste as equipes ou filtre pelo novo nome e mostre a alteração vinda diretamente do banco.
5. Execute pelo menu as três opções de JOIN (1:1, 1:N e N:M).

Substitua `ID_REAL` pelo ID da equipe cadastrada. Para evitar conflito com os nomes únicos, use um nome de equipe que ainda não exista.

## Vídeo de apresentação

Vídeo no YouTube (modo **Não listado**): **inserir o link aqui depois da publicação**.

O roteiro curto com falas de **ambos os integrantes** está em [`ROTEIRO_VIDEO.md`](ROTEIRO_VIDEO.md). O vídeo deve identificar os integrantes, mostrar modelo, conexão, operações e demonstração da sincronização SQL ↔ Python, com duração de até **12 minutos**.
