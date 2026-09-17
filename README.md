# CTF Manager

Projeto desenvolvido para a disciplina de **Banco de Dados – C07**.

## Integrantes

- Felipe Penha Pereira Duarte
- João Amback Kovacsik Selim

## Tema

**Sistema de gerenciamento de competições CTF (Capture The Flag).**

## Descrição

O projeto consiste na modelagem de um banco de dados para uma plataforma de competições de cibersegurança no formato CTF.

O sistema foi pensado para permitir o cadastro de usuários e equipes, a criação de competições, o gerenciamento de desafios e regulamentos, o registro das submissões realizadas pelos participantes e o controle das equipes inscritas em cada competição.

A modelagem foi estruturada de forma a representar diferentes tipos de relacionamento entre as entidades, incluindo relacionamentos **1:1**, **1:N** e **N:M**.

## Entidades

O modelo possui as seguintes tabelas:

- `usuario`
- `equipe`
- `competicao`
- `regulamento`
- `desafio`
- `submissao`
- `inscricao_equipe`

A tabela `inscricao_equipe` é utilizada como tabela intermediária para representar o relacionamento N:M entre equipes e competições.

## Principais relacionamentos

- Uma equipe pode possuir vários usuários.
- Uma competição possui um regulamento.
- Uma competição pode possuir vários desafios.
- Um usuário pode realizar várias submissões.
- Um desafio pode receber várias submissões.
- Uma equipe pode participar de várias competições, e uma competição pode possuir várias equipes.

## Arquivos do repositório

- `README.md` — descrição geral do projeto.
- Arquivo `.mwb` — modelagem do banco de dados desenvolvida no MySQL Workbench.
