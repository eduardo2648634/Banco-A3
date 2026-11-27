
import sqlite3

conexao = sqlite3.connect("reciclagem_completo.db")
cursor = conexao.cursor()

cursor.execute("""
SELECT name, tbl_name, sql
FROM sqlite_master
WHERE type = 'trigger'
""")

triggers = cursor.fetchall()

print("\n===== TRIGGERS DO BANCO =====")

for nome, tabela, codigo in triggers:
    print("\nNome:", nome)
    print("Tabela:", tabela)
    print("Código SQL:")
    print(codigo)
    print("-" * 50)

conexao.close()
