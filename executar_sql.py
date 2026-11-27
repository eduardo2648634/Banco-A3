
import sqlite3

# Criar ou abrir o banco
conexao = sqlite3.connect("reciclagem_completo.db")

# Ativar chaves estrangeiras
conexao.execute("PRAGMA foreign_keys = ON")

try:
    # Ler o arquivo SQL
    with open("banco_completo.sql", "r", encoding="utf-8") as arquivo:
        sql = arquivo.read()

    # Executar os comandos SQL
    conexao.executescript(sql)

    conexao.commit()

    print("Banco criado com sucesso!")
    print("Tabelas criadas!")
    print("Indices criados!")
    print("Views criadas!")
    print("Triggers criados!")
    print("Dados de teste inseridos!")

except sqlite3.Error as erro:
    print("Erro no SQL:", erro)

finally:
    conexao.close()
