import importlib
import sys
import types
import unittest
from pathlib import Path
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "terceiraEntrega"))

try:
    import mysql.connector
except ImportError:
    modulo_mysql = types.ModuleType("mysql")
    modulo_connector = types.ModuleType("mysql.connector")
    modulo_connector.Error = type("Error", (Exception,), {})
    modulo_mysql.connector = modulo_connector
    sys.modules["mysql"] = modulo_mysql
    sys.modules["mysql.connector"] = modulo_connector

try:
    import dotenv
except ImportError:
    modulo_dotenv = types.ModuleType("dotenv")
    modulo_dotenv.load_dotenv = lambda: None
    sys.modules["dotenv"] = modulo_dotenv

main = importlib.import_module("main")
entidades = importlib.import_module("entidades")
consultas = importlib.import_module("consultas")


class TestCTFManager(unittest.TestCase):
    def test_sete_entidades_e_crud(self):
        self.assertEqual(len(entidades.ENTIDADES), 7)
        for nome in entidades.ENTIDADES:
            self.assertTrue(entidades.campos_insercao(nome))
            self.assertTrue(entidades.campos_atualizacao(nome))
            self.assertIn("id", entidades.campos_filtro(nome))
            self.assertIn("id", entidades.campos_visualizacao(nome))

    def test_dados_sensiveis_ocultos(self):
        self.assertNotIn("senha", entidades.campos_visualizacao("Usuario"))
        self.assertNotIn("flag", entidades.campos_visualizacao("Desafio"))
        self.assertNotIn("correta", entidades.campos_atualizacao("Submissao"))
        self.assertNotIn("pontuacaoFinal", entidades.campos_atualizacao("inscricaoEquipe"))

    def test_joins_cobrem_relacionamentos(self):
        self.assertIn("JOIN Regulamento", consultas.CONSULTAS["1"][1])
        self.assertIn("JOIN Usuario", consultas.CONSULTAS["2"][1])
        self.assertIn("JOIN inscricaoEquipe", consultas.CONSULTAS["3"][1])
        self.assertIn("JOIN Equipe", consultas.CONSULTAS["3"][1])

    def test_conversao(self):
        self.assertEqual(main.converter_valor("42", "inteiro"), 42)
        self.assertEqual(str(main.converter_valor("2026-12-01", "data")), "2026-12-01")
        self.assertEqual(str(main.converter_valor("2026-12-01 15:00:00", "datahora")), "2026-12-01 15:00:00")
        with self.assertRaises(ValueError):
            main.converter_valor("xx", "inteiro")

    def test_delete_obrigatoriamente_por_id(self):
        with patch("builtins.input", side_effect=["4", "s"]), patch.object(main, "consultar", return_value=[{"id": 4}]), patch.object(main, "executar", return_value=1) as executar:
            main.excluir(object(), "Equipe")
            self.assertEqual(executar.call_args.args[1], "DELETE FROM `Equipe` WHERE id = %s")
            self.assertEqual(executar.call_args.args[2], (4,))

    def test_update_sem_filtro_exige_confirmacao(self):
        with patch("builtins.input", side_effect=["1", "Outro nome", "0", "errado"]), patch.object(main, "executar") as executar:
            main.atualizar(object(), "Equipe")
            executar.assert_not_called()

    def test_update_sem_filtro_confirmado(self):
        with patch("builtins.input", side_effect=["1", "Teste", "0", "ATUALIZAR TODOS"]), patch.object(main, "executar", return_value=3) as executar:
            main.atualizar(object(), "Equipe")
            self.assertEqual(executar.call_args.args[1], "UPDATE `Equipe` SET `nome` = %s")
            self.assertEqual(executar.call_args.args[2], ("Teste",))

    def test_sql_contem_objetos(self):
        sql = (ROOT / "segundaEntrega.sql").read_text(encoding="utf-8")
        self.assertEqual(sql.count("CREATE TABLE "), 7)
        self.assertIn("CREATE VIEW vw_ranking_ctf", sql)
        self.assertIn("CREATE FUNCTION fn_pontuacao_equipe", sql)
        self.assertIn("CREATE TRIGGER trg_pontuar_exclusao_submissao", sql)
        self.assertIn("CREATE ROLE IF NOT EXISTS", sql)
        self.assertNotIn("\n--", sql)


if __name__ == "__main__":
    unittest.main()
