
import sqlite3
import unicodedata
from datetime import date

# ==========================================
# CONEXAO COM O BANCO
# ==========================================

def conectar():
    conexao = sqlite3.connect("reciclagem_completo.db")
    conexao.execute("PRAGMA foreign_keys = ON")
    return conexao


# ==========================================
# PREPARAR TABELA DE RESGATE
# ==========================================

def preparar_banco():
    conexao = conectar()
    cursor = conexao.cursor()

    # Adiciona o campo de valor resgatado
    colunas = [
        coluna[1]
        for coluna in cursor.execute(
            "PRAGMA table_info(RESGATE)"
        ).fetchall()
    ]

    if "valor_resgatado" not in colunas:
        cursor.execute("""
            ALTER TABLE RESGATE
            ADD COLUMN valor_resgatado REAL DEFAULT 0
        """)

    # Criar recompensa em dinheiro, caso ainda nao exista
    cursor.execute("""
        SELECT id_recompensa
        FROM RECOMPENSA
        WHERE nome = 'Recompensa em dinheiro'
        LIMIT 1
    """)

    recompensa = cursor.fetchone()

    if recompensa is None:
        cursor.execute("""
            INSERT INTO RECOMPENSA
            (nome, descricao, pontos_necessarios,
             tipo_recompensa, status)
            VALUES (?, ?, ?, ?, ?)
        """, (
            "Recompensa em dinheiro",
            "Valor ganho atraves da reciclagem",
            0,
            "Dinheiro",
            "Ativa"
        ))

    conexao.commit()
    conexao.close()


# ==========================================
# IDENTIFICAR TIPO DE MATERIAL
# ==========================================

def normalizar(texto):
    texto = unicodedata.normalize("NFD", texto.lower())
    return "".join(
        letra for letra in texto
        if unicodedata.category(letra) != "Mn"
    )


# ==========================================
# CALCULAR VALOR GANHO PELO USUARIO
# ==========================================

def calcular_recompensa(id_usuario):

    conexao = conectar()
    cursor = conexao.cursor()

    cursor.execute("""
        SELECT M.categoria, SUM(D.quantidade)
        FROM DESCARTE D
        INNER JOIN MATERIAL M
        ON D.id_material = M.id_material
        WHERE D.id_usuario = ?
        GROUP BY M.categoria
    """, (id_usuario,))

    descartes = cursor.fetchall()
    conexao.close()

    total_eletronico = 0
    total_normal = 0

    for categoria, quantidade in descartes:

        categoria = normalizar(categoria)

        if "eletron" in categoria:
            total_eletronico += quantidade

        elif "normal" in categoria:
            total_normal += quantidade

    # Cada 10 eletronicos = R$ 100
    recompensa_eletronico = (
        int(total_eletronico // 10) * 100
    )

    # Cada 10 lixos normais = R$ 50
    recompensa_normal = (
        int(total_normal // 10) * 50
    )

    total = recompensa_eletronico + recompensa_normal

    return total


# ==========================================
# CONSULTAR SALDO DISPONIVEL
# ==========================================

def consultar_saldo(id_usuario):

    conexao = conectar()
    cursor = conexao.cursor()

    ganho = calcular_recompensa(id_usuario)

    cursor.execute("""
        SELECT COALESCE(SUM(valor_resgatado), 0)
        FROM RESGATE
        WHERE id_usuario = ?
    """, (id_usuario,))

    resgatado = cursor.fetchone()[0]

    saldo = ganho - resgatado

    conexao.close()

    return max(0, saldo)


# ==========================================
# REGISTRAR DESCARTE
# ==========================================

def registrar_descarte(
    id_usuario,
    id_material,
    id_ponto,
    quantidade
):

    if quantidade <= 0:
        print("Quantidade invalida!")
        return

    conexao = conectar()
    cursor = conexao.cursor()

    cursor.execute("""
        INSERT INTO DESCARTE
        (id_usuario, id_material, id_ponto,
         quantidade, data_descarte, status)
        VALUES (?, ?, ?, ?, ?, ?)
    """, (
        id_usuario,
        id_material,
        id_ponto,
        quantidade,
        date.today().isoformat(),
        "Registrado"
    ))

    conexao.commit()
    conexao.close()

    print("Descarte registrado com sucesso!")


# ==========================================
# REALIZAR RESGATE
# ==========================================

def resgatar_recompensa(id_usuario):

    conexao = conectar()
    cursor = conexao.cursor()

    # Verificar quantos resgates foram realizados
    cursor.execute("""
        SELECT COUNT(*)
        FROM RESGATE
        WHERE id_usuario = ?
    """, (id_usuario,))

    quantidade_resgates = cursor.fetchone()[0]

    # Limite de 3 resgates
    if quantidade_resgates >= 3:
        print("Limite de 3 resgates atingido!")
        conexao.close()
        return

    # Consultar saldo
    saldo = consultar_saldo(id_usuario)

    if saldo <= 0:
        print("Voce nao possui saldo para resgatar!")
        conexao.close()
        return

    # Localizar recompensa em dinheiro
    cursor.execute("""
        SELECT id_recompensa
        FROM RECOMPENSA
        WHERE nome = 'Recompensa em dinheiro'
        LIMIT 1
    """)

    recompensa = cursor.fetchone()

    if recompensa is None:
        print("Recompensa nao encontrada!")
        conexao.close()
        return

    id_recompensa = recompensa[0]

    # Registrar resgate
    cursor.execute("""
        INSERT INTO RESGATE
        (id_usuario, id_recompensa, data_resgate,
         pontos_utilizados, status, valor_resgatado)
        VALUES (?, ?, ?, ?, ?, ?)
    """, (
        id_usuario,
        id_recompensa,
        date.today().isoformat(),
        0,
        "Concluido",
        saldo
    ))

    conexao.commit()
    conexao.close()

    print("--------------------------------")
    print("RESGATE REALIZADO COM SUCESSO!")
    print(f"Valor recebido: R$ {saldo:.2f}")
    print(f"Resgates utilizados: {quantidade_resgates + 1}/3")
    print("--------------------------------")


# ==========================================
# CONSULTAR EXTRATO DO USUARIO
# ==========================================

def consultar_extrato(id_usuario):

    conexao = conectar()
    cursor = conexao.cursor()

    ganho = calcular_recompensa(id_usuario)

    cursor.execute("""
        SELECT COALESCE(SUM(valor_resgatado), 0),
               COUNT(*)
        FROM RESGATE
        WHERE id_usuario = ?
    """, (id_usuario,))

    resgatado, quantidade = cursor.fetchone()

    saldo = ganho - resgatado

    print("\n========== EXTRATO ==========")
    print(f"Usuario: {id_usuario}")
    print(f"Total ganho: R$ {ganho:.2f}")
    print(f"Total resgatado: R$ {resgatado:.2f}")
    print(f"Saldo disponivel: R$ {saldo:.2f}")
    print(f"Resgates realizados: {quantidade}/3")
    print("=============================\n")

    conexao.close()


# ==========================================
# INICIAR SISTEMA
# ==========================================

preparar_banco()

print("Sistema de recompensas iniciado!")


import sqlite3
from datetime import date


def conectar():
    conexao = sqlite3.connect("reciclagem_completo.db")
    conexao.execute("PRAGMA foreign_keys = ON")
    return conexao


# PROCEDURE ADAPTADA 1:
# Consultar saldo do usuario

def consultar_saldo(id_usuario):

    conexao = conectar()
    cursor = conexao.cursor()

    cursor.execute("""
        SELECT nome, total_ganho, total_resgatado,
               saldo_disponivel, resgates_restantes
        FROM vw_saldo_usuario
        WHERE id_usuario = ?
    """, (id_usuario,))

    resultado = cursor.fetchone()
    conexao.close()

    if resultado:
        print("\n===== SALDO DO USUARIO =====")
        print("Nome:", resultado[0])
        print(f"Total ganho: R$ {resultado[1]:.2f}")
        print(f"Total resgatado: R$ {resultado[2]:.2f}")
        print(f"Saldo disponível: R$ {resultado[3]:.2f}")
        print("Resgates restantes:", resultado[4])
    else:
        print("Usuario nao encontrado!")


# PROCEDURE ADAPTADA 2:
# Registrar descarte

def registrar_descarte(id_usuario, id_material,
                       id_ponto, quantidade):

    conexao = conectar()
    cursor = conexao.cursor()

    try:
        cursor.execute("""
            INSERT INTO DESCARTE
            (id_usuario, id_material, id_ponto,
             quantidade, data_descarte, status)
            VALUES (?, ?, ?, ?, ?, 'Registrado')
        """, (
            id_usuario,
            id_material,
            id_ponto,
            quantidade,
            date.today().isoformat()
        ))

        conexao.commit()
        print("Descarte registrado com sucesso!")

    except sqlite3.Error as erro:
        print("Erro ao registrar descarte:", erro)

    finally:
        conexao.close()


# PROCEDURE ADAPTADA 3:
# Realizar resgate

def realizar_resgate(id_usuario):

    conexao = conectar()
    cursor = conexao.cursor()

    try:
        cursor.execute("""
            SELECT id_recompensa
            FROM RECOMPENSA
            WHERE tipo_recompensa = 'Dinheiro'
            AND status = 'Ativa'
            LIMIT 1
        """)

        recompensa = cursor.fetchone()

        if recompensa is None:
            print("Recompensa nao encontrada!")
            return

        id_recompensa = recompensa[0]

        cursor.execute("""
            SELECT saldo_disponivel, resgates_restantes
            FROM vw_saldo_usuario
            WHERE id_usuario = ?
        """, (id_usuario,))

        dados = cursor.fetchone()

        if dados is None:
            print("Usuario nao encontrado!")
            return

        saldo, restantes = dados

        if restantes <= 0:
            print("Limite de 3 resgates atingido!")
            return

        if saldo <= 0:
            print("Saldo insuficiente!")
            return

        cursor.execute("""
            INSERT INTO RESGATE
            (id_usuario, id_recompensa, data_resgate,
             pontos_utilizados, valor_resgatado, status)
            VALUES (?, ?, ?, 0, ?, 'Concluido')
        """, (
            id_usuario,
            id_recompensa,
            date.today().isoformat(),
            saldo
        ))

        conexao.commit()

        print(f"Resgate realizado: R$ {saldo:.2f}")

    except sqlite3.Error as erro:
        conexao.rollback()
        print("Erro no resgate:", erro)

    finally:
        conexao.close()


# TESTE DAS FUNCOES
if __name__ == "__main__":
    consultar_saldo(1)

